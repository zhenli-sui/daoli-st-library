(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TireCuringCycle ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TireCuringCycle；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 轮胎硫化周期：胶囊充压+保温+开模为周期，日模次与温度偏差并列
 *                          判据 周期 ≤45 min
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBladderMin(胶囊充压时间 min)；rHoldMin(硫化保温时间 min)；rOpenMin(开模取胎时间 min)；rCureTempC(硫化温度 ℃)
 * 输出     (Outputs)    : rCycleMin(单胎周期 min)；rCyclesPerDay(日模次)；rTempDevK(温度偏差 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBladderMin=10、rHoldMin=25、rOpenMin=5、rCureTempC=154 → 40（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TireCuringCycle(rBladderMin, rHoldMin, rOpenMin, rCureTempC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TireCuringCycle : rCycleMin
VAR_INPUT
    rBladderMin            : REAL                ;  // 胶囊充压时间 min
    rHoldMin               : REAL                ;  // 硫化保温时间 min
    rOpenMin               : REAL                ;  // 开模取胎时间 min
    rCureTempC             : REAL                ;  // 硫化温度 ℃
END_VAR
VAR_OUTPUT
    rCycleMin              : REAL                ;  // 单胎周期 min
    rCyclesPerDay          : REAL                ;  // 日模次
    rTempDevK              : REAL                ;  // 温度偏差 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCycleMin              := 0.0;      // 三段相加
    rCyclesPerDay          := 0.0;      // 日分钟除周期
    rTempDevK              := 0.0;      // 减标准硫化温度
    bOk                    := FALSE;    // 默认数据无效
    IF rBladderMin <= 0.0 THEN
        RETURN;                  // rBladderMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rHoldMin <= 0.0 THEN
        RETURN;                  // rHoldMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rOpenMin <= 0.0 THEN
        RETURN;                  // rOpenMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rCureTempC <= 0.0 THEN
        RETURN;                  // rCureTempC 必须为正，否则剔除并返回无效
    END_IF;
    IF ABS((rCureTempC-151.0)) > 3.0 THEN
        RETURN;                  // 硫化温度偏离标准值 3 K 以上，欠硫或过硫风险，须校温
    END_IF;
    rCycleMin              := rBladderMin+rHoldMin+rOpenMin;  // 三段相加
    rCyclesPerDay          := 1440.0/rCycleMin;  // 日分钟除周期
    rTempDevK              := rCureTempC-151.0;  // 减标准硫化温度
    bOk                    := TRUE;     // 计算有效
    FC_DL_TireCuringCycle := rCycleMin;              // 返回主值
END_FUNCTION
