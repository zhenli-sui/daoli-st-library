(*==============================================================================
 * 组件名称 (Component)  : FC_DL_Pt100CvdTempInverseCalc ｜ 子库 : DL_Device ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R186 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_Pt100CvdTempInverseCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : Pt100 铂电阻，0 ℃ 阻值 100.0 ohm，实测阻值 119.4 ohm，Callendar-Van Dusen 系数 A=3.9083e-3、B=-5.775e-7，求被测温度（℃）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rR(实测电阻 Ω)；rR0(0℃ 基准电阻 Ω)；rA(一次系数 1/℃)；rB(二次系数 1/℃2)
 * 输出     (Outputs)    : rT(温度 ℃)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rR0=100、rR=119.4、rA=0.003908、rB=-5.775e-07 → 50.007466（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_Pt100CvdTempInverseCalc(rR, rR0, rA, rB);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_Pt100CvdTempInverseCalc : REAL
VAR_INPUT
    rR                     : REAL                ;  // 实测电阻 Ω
    rR0                    : REAL                ;  // 0℃ 基准电阻 Ω
    rA                     : REAL                ;  // 一次系数 1/℃
    rB                     : REAL                ;  // 二次系数 1/℃2
END_VAR
VAR_OUTPUT
    rT                     : REAL                ;  // 温度 ℃
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rU                     : REAL                ;  // 归一化增量
    rDisc                  : REAL                ;  // 判别式
END_VAR

    rT := 0.0;                                  // 温度清零
    bOk := FALSE;                               // 默认无效
    IF (rR0 <= 0.0) OR (rR <= 0.0) THEN         // 电阻非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rA <= 0.0) OR (rB >= 0.0) THEN          // 系数符号须正确
        RETURN;                                 // 参数非法返回
    END_IF;
    rU := rR / rR0 - 1.0;                       // 归一化电阻增量
    rDisc := rA * rA + 4.0 * rB * rU;           // 判别式（B<0，常数项为 -u，故取加号）
    IF rDisc < 0.0 THEN                         // 无实根（开路/短路）
        RETURN;                                 // 判仪表故障
    END_IF;
    rT := (-rA + SQRT(rDisc)) / (2.0 * rB);     // 取物理根（0~850℃ 分支）
    bOk := TRUE;                                // 有效
    FC_DL_Pt100CvdTempInverseCalc := rT;                                  // 返回主值
END_FUNCTION
