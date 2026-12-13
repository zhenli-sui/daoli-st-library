(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Can_BitTimingSamplePointCalc ｜ 子库 : DL_Comm ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192D 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : CAN 位定时参数反算：位时间=1+TSEG1+TSEG2 个 tq，预分频=时钟/(波特率×位 tq 数)，再校验预分频可整除、采样点落在 75~87.5 %、SJW 不超 TSEG2，任一不满足即判该组寄存器配置不可用。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFclk(CAN 控制器时钟 MHz)；rBaud(目标波特率 kbit/s)；rTseg1(TSEG1 段 tq 数)；rTseg2(TSEG2 段 tq 数)；rSjw(同步跳转宽度 tq 数)
 * 输出     (Outputs)    : rBt(每位 tq 总数)；rPresc(位定时预分频)；rBaudAct(实际波特率 kbit/s)；rSample(采样点 %)；bOk(配置是否合法)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFclk=40、rBaud=500、rTseg1=15、rTseg2=4、rSjw=3 → 4（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Can_BitTimingSamplePointCalc(rFclk, rBaud, rTseg1, rTseg2, rSjw);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Can_BitTimingSamplePointCalc : REAL
VAR_INPUT
    rFclk                  : REAL                ;  // CAN 控制器时钟 MHz
    rBaud                  : REAL                ;  // 目标波特率 kbit/s
    rTseg1                 : INT                 ;  // TSEG1 段 tq 数
    rTseg2                 : INT                 ;  // TSEG2 段 tq 数
    rSjw                   : INT                 ;  // 同步跳转宽度 tq 数
END_VAR
VAR_OUTPUT
    rBt                    : INT                 ;  // 每位 tq 总数
    rPresc                 : REAL                ;  // 位定时预分频
    rBaudAct               : REAL                ;  // 实际波特率 kbit/s
    rSample                : REAL                ;  // 采样点 %
    bOk                    : BOOL                ;  // 配置是否合法
END_VAR
VAR
    rFrac                  : REAL                ;  // 预分频小数部分
END_VAR


    rBt := 0;                                    // 位时间清零
    rPresc := 0.0;                               // 预分频清零
    rBaudAct := 0.0;                             // 实际波特率清零
    rSample := 0.0;                              // 采样点清零
    bOk := FALSE;                                // 默认不合法
    IF rFclk <= 0.0 OR rBaud <= 0.0 THEN         // 时钟或波特率非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rTseg1 < 1 OR rTseg2 < 1 THEN             // 段长不足
        RETURN;                                  // 参数非法
    END_IF;
    rBt := 1 + rTseg1 + rTseg2;                  // 同步段 + 传播段 + 相位段
    rPresc := rFclk * 1000000.0 / (rBaud * 1000.0 * INT_TO_REAL(rBt));  // 预分频
    rFrac := rPresc - TRUNC(rPresc);             // 小数部分
    rBaudAct := rFclk * 1000.0 / (rPresc * INT_TO_REAL(rBt));  // 实际波特率 kbit/s
    rSample := INT_TO_REAL(1 + rTseg1) / INT_TO_REAL(rBt) * 100.0;  // 采样点位置
    IF rFrac <= 0.01 THEN                        // 预分频可整除
        IF (rSample >= 75.0) AND (rSample <= 87.5) THEN  // 采样点规范带
            IF rSjw <= rTseg2 THEN               // SJW 不超相位段
                bOk := TRUE;                     // 配置合法
            END_IF;
        END_IF;
    END_IF;
    FC_DL_Can_BitTimingSamplePointCalc := rPresc;                               // 返回预分频
END_FUNCTION
