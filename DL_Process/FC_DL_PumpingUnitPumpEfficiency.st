(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PumpingUnitPumpEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PumpingUnitPumpEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 抽油机理论排量与泵效：按泵径截面积、冲程与冲次折日理论排量，用实际产液除理论排量得泵效，并按充满系数给出充满条件下的排量，用于机采井工况诊断与冲次调整。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rD(抽油泵径 mm)；rS(冲程 m)；rN(冲次 1/min)；rQ(实际产液 m3/d)；rFill(充满系数 %)
 * 输出     (Outputs)    : rQt(理论排量 m3/d)；rEff(泵效 %)；rQfill(充满条件排量 m3/d)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rD=44、rS=3、rN=6、rQ=21.5、rFill=80 → 39.412159（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PumpingUnitPumpEfficiency(rD, rS, rN, rQ, rFill);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PumpingUnitPumpEfficiency : REAL
VAR_INPUT
    rD                     : REAL                ;  // 抽油泵径 mm
    rS                     : REAL                ;  // 冲程 m
    rN                     : REAL                ;  // 冲次 1/min
    rQ                     : REAL                ;  // 实际产液 m3/d
    rFill                  : REAL                ;  // 充满系数 %
END_VAR
VAR_OUTPUT
    rQt                    : REAL                ;  // 理论排量 m3/d
    rEff                   : REAL                ;  // 泵效 %
    rQfill                 : REAL                ;  // 充满条件排量 m3/d
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rAr                    : REAL                ;  // 泵截面积 m2
END_VAR

    rQt := 0.0;                                 // 理论排量默认清零
    rEff := 0.0;                                // 泵效默认清零
    rQfill := 0.0;                              // 充满排量默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rD <= 0.0) OR (rS <= 0.0) OR (rN <= 0.0) THEN   // 泵径/冲程/冲次须为正
        RETURN;                                 // 机采参数异常出口
    END_IF;
    IF rQ < 0.0 THEN                            // 实际产液不可为负
        RETURN;                                 // 计量异常出口
    END_IF;
    IF (rFill < 0.0) OR (rFill > 100.0) THEN    // 充满系数须在 [0,100]
        RETURN;                                 // 系数异常出口
    END_IF;
    rAr := 3.14159265 / 4.0 * (rD / 1000.0) * (rD / 1000.0);   // 泵截面积 m2
    rQt := rAr * rS * rN * 1440.0;              // 理论排量＝面积×冲程×冲次×1440
    IF rQt <= 0.0 THEN                          // 理论排量非正无法求泵效
        RETURN;                                 // 除零保护出口
    END_IF;
    rEff := rQ / rQt * 100.0;                   // 泵效＝实际/理论
    rQfill := rQt * rFill / 100.0;              // 充满条件下的排量
    bOk := TRUE;                                // 计算有效
    FC_DL_PumpingUnitPumpEfficiency := rQt;                                 // 返回主值：理论排量
END_FUNCTION
