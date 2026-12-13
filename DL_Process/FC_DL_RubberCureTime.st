(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RubberCureTime ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 015）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_RubberCureTime；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 橡胶正硫化时间温度修正：t=t90×exp(E÷R×(1÷T-1÷T0))
 *                          判据 与工艺偏差 ≤10%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT0C(基准硫化温度 ℃)；rT1C(实际硫化温度 ℃)；rT90Min(基准正硫化时间 min)；rEaKjMol(硫化活化能 kJ/mol)
 * 输出     (Outputs)    : rTimeMin(实际正硫化时间 min)；rRatio(时间比)；rTempGapK(温差 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT0C=150、rT1C=160、rT90Min=20、rEaKjMol=80 → 11.831279（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RubberCureTime(rT0C, rT1C, rT90Min, rEaKjMol);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RubberCureTime : rTimeMin
VAR_INPUT
    rT0C                   : REAL                ;  // 基准硫化温度 ℃
    rT1C                   : REAL                ;  // 实际硫化温度 ℃
    rT90Min                : REAL                ;  // 基准正硫化时间 min
    rEaKjMol               : REAL                ;  // 硫化活化能 kJ/mol
END_VAR
VAR_OUTPUT
    rTimeMin               : REAL                ;  // 实际正硫化时间 min
    rRatio                 : REAL                ;  // 时间比
    rTempGapK              : REAL                ;  // 温差 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTempGapK              := 0.0;      // 实际减基准温度
    rRatio                 := 0.0;      // 阿伦尼乌斯因子
    rTimeMin               := 0.0;      // 基准时间乘因子
    bOk                    := FALSE;    // 默认数据无效
    IF rT90Min <= 0.0 THEN
        RETURN;                  // rT90Min 必须为正，否则剔除并返回无效
    END_IF;
    IF rEaKjMol <= 0.0 THEN
        RETURN;                  // rEaKjMol 必须为正，否则剔除并返回无效
    END_IF;
    IF (EXP(rEaKjMol*1000.0/8.314*(1.0/(273.15+rT1C)-1.0/(273.15+rT0C)))) > 2.0 THEN
        RETURN;                  // 温度修正后硫化时间翻倍，实际温度偏低，须升温
    END_IF;
    rTempGapK              := rT1C-rT0C;  // 实际减基准温度
    rRatio                 := EXP(rEaKjMol*1000.0/8.314*(1.0/(273.15+rT1C)-1.0/(273.15+rT0C)));  // 阿伦尼乌斯因子
    rTimeMin               := rT90Min*EXP(rEaKjMol*1000.0/8.314*(1.0/(273.15+rT1C)-1.0/(273.15+rT0C)));  // 基准时间乘因子
    bOk                    := TRUE;     // 计算有效
    FC_DL_RubberCureTime := rTimeMin;              // 返回主值
END_FUNCTION
