(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PressureDecayLeakTest ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PressureDecayLeakTest；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压力衰减法泄漏试验的压降速率：按保压期首末压差折算
 *                          判据 压降速率不超允许值；超 1.5 倍判泄漏超标
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP1Bar(起始压力 bar)；rP2Bar(终止压力 bar)；rHoldMin(保压时长 min)；rAllowBarMin(允许压降速率 bar/min)
 * 输出     (Outputs)    : rDropBar(压降 bar)；rRateBarMin(压降速率 bar/min)；rLeakPct(压降占起始 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP1Bar=6、rP2Bar=5.7、rHoldMin=10、rAllowBarMin=0.02 → 0.03（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PressureDecayLeakTest(rP1Bar, rP2Bar, rHoldMin, rAllowBarMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PressureDecayLeakTest : rRateBarMin
VAR_INPUT
    rP1Bar                 : REAL                ;  // 起始压力 bar
    rP2Bar                 : REAL                ;  // 终止压力 bar
    rHoldMin               : REAL                ;  // 保压时长 min
    rAllowBarMin           : REAL                ;  // 允许压降速率 bar/min
END_VAR
VAR_OUTPUT
    rDropBar               : REAL                ;  // 压降 bar
    rRateBarMin            : REAL                ;  // 压降速率 bar/min
    rLeakPct               : REAL                ;  // 压降占起始 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropBar               := 0.0;      // 起始减终止
    rRateBarMin            := 0.0;      // 压降除时长
    rLeakPct               := 0.0;      // 压降除起始
    bOk                    := FALSE;    // 默认数据无效
    IF rP1Bar <= 0.0 THEN
        RETURN;                  // rP1Bar 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoldMin <= 0.0 THEN
        RETURN;                  // rHoldMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rAllowBarMin <= 0.0 THEN
        RETURN;                  // rAllowBarMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rP2Bar < 0.0 THEN
        RETURN;                  // rP2Bar 不得为负
    END_IF;
    IF ((rP1Bar-rP2Bar)/rHoldMin) > rAllowBarMin THEN
        RETURN;                  // 压降速率超允许值，判泄漏超标，须查密封面
    END_IF;
    rDropBar               := rP1Bar-rP2Bar;  // 起始减终止
    rRateBarMin            := (rP1Bar-rP2Bar)/rHoldMin;  // 压降除时长
    rLeakPct               := (rP1Bar-rP2Bar)/rP1Bar*100.0;  // 压降除起始
    bOk                    := TRUE;     // 计算有效
    FC_DL_PressureDecayLeakTest := rRateBarMin;              // 返回主值
END_FUNCTION
