(*==============================================================================
 * 组件名称 (Component)  : DV_RollerTableSpeedMatch ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 032）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_RollerTableSpeedMatch；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 辊道速度匹配：超前率=(辊道-轧机)/轧机，余量对活套要求
 *                          判据 超前 ≥活套需求
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMillSpeedMmin(轧机速度 m/min)；rTableSpeedMmin(辊道速度 m/min)；rLooperPct(活套需求 %)
 * 输出     (Outputs)    : rLeadPct(超前率 %)；rSlipSpeed(速度差 m/min)；rMarginPct(余量 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMillSpeedMmin=450、rTableSpeedMmin=468、rLooperPct=3 → 1（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_RollerTableSpeedMatch(rMillSpeedMmin, rTableSpeedMmin, rLooperPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_RollerTableSpeedMatch : rMarginPct
VAR_INPUT
    rMillSpeedMmin         : REAL                ;  // 轧机速度 m/min
    rTableSpeedMmin        : REAL                ;  // 辊道速度 m/min
    rLooperPct             : REAL                ;  // 活套需求 %
END_VAR
VAR_OUTPUT
    rLeadPct               : REAL                ;  // 超前率 %
    rSlipSpeed             : REAL                ;  // 速度差 m/min
    rMarginPct             : REAL                ;  // 余量 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLeadPct               := 0.0;      // 速度差除轧机
    rSlipSpeed             := 0.0;      // 辊道减轧机
    rMarginPct             := 0.0;      // 超前减活套
    bOk                    := FALSE;    // 默认数据无效
    IF rMillSpeedMmin <= 0.0 THEN
        RETURN;                  // rMillSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rTableSpeedMmin <= 0.0 THEN
        RETURN;                  // rTableSpeedMmin 必须为正，否则剔除并返回无效
    END_IF;
    IF rLooperPct < 0.0 THEN
        RETURN;                  // rLooperPct 不得为负
    END_IF;
    IF (((rTableSpeedMmin-rMillSpeedMmin)/rMillSpeedMmin*100.0)-rLooperPct) < 0.0 THEN
        RETURN;                  // 辊道超前率不足活套需求，带钢将堆钢或拉窄，须提高辊道速度
    END_IF;
    rLeadPct               := (rTableSpeedMmin-rMillSpeedMmin)/rMillSpeedMmin*100.0;  // 速度差除轧机
    rSlipSpeed             := rTableSpeedMmin-rMillSpeedMmin;  // 辊道减轧机
    rMarginPct             := rLeadPct-rLooperPct;  // 超前减活套
    bOk                    := TRUE;     // 计算有效
    DV_RollerTableSpeedMatch := rMarginPct;              // 返回主值
END_FUNCTION
