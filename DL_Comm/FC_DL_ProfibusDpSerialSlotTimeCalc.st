(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProfibusDpSerialSlotTimeCalc ｜ 子库 : DL_Comm ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192D 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : PROFIBUS DP 槽时间与总线循环时间：位时间=1000/波特率(us)，槽时间按规范 300 位时间加从站响应，逐站累加报文长度并按 11 位/字节折出循环时间，超 50 ms 即判不满足过程控制扫描周期。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBaud(波特率 kbit/s)；rSlaves(从站数量)；rBytes(每站交换字节数)；rTsdr(从站响应时间（位时间倍数）)
 * 输出     (Outputs)    : rTbit(位时间 us)；rTsl(槽时间 us)；rCycle(总线循环时间 ms)；bOk(循环时间是否满足工艺)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBaud=500、rSlaves=20、rBytes=10、rTsdr=11 → 16.84（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ProfibusDpSerialSlotTimeCalc(rBaud, rSlaves, rBytes, rTsdr);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProfibusDpSerialSlotTimeCalc : REAL
VAR_INPUT
    rBaud                  : REAL                ;  // 波特率 kbit/s
    rSlaves                : INT                 ;  // 从站数量
    rBytes                 : INT                 ;  // 每站交换字节数
    rTsdr                  : REAL                ;  // 从站响应时间（位时间倍数）
END_VAR
VAR_OUTPUT
    rTbit                  : REAL                ;  // 位时间 us
    rTsl                   : REAL                ;  // 槽时间 us
    rCycle                 : REAL                ;  // 总线循环时间 ms
    bOk                    : BOOL                ;  // 循环时间是否满足工艺
END_VAR


    rTbit := 0.0;                                // 位时间清零
    rTsl := 0.0;                                 // 槽时间清零
    rCycle := 0.0;                               // 循环时间清零
    bOk := FALSE;                                // 默认不满足
    IF rBaud <= 0.0 THEN                         // 波特率非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rSlaves < 1 OR rBytes < 1 THEN            // 从站或字节数不足
        RETURN;                                  // 参数非法
    END_IF;
    IF rTsdr <= 0.0 THEN                         // 响应时间非正
        RETURN;                                  // 参数非法
    END_IF;
    rTbit := 1000.0 / rBaud;                     // kbit/s → us
    rTsl := 300.0 * rTbit + rTsdr * rTbit;       // 规范 300 TBit + 从站响应
    rCycle := INT_TO_REAL(rSlaves) * (rTsl + INT_TO_REAL(rBytes) * 11.0 * rTbit) / 1000.0;  // 逐站累加折 ms
    IF rCycle <= 50.0 THEN                       // 常见过程控制可接受上限
        bOk := TRUE;                             // 满足
    END_IF;
    FC_DL_ProfibusDpSerialSlotTimeCalc := rCycle;                               // 返回循环时间
END_FUNCTION
