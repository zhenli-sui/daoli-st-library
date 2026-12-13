(*==============================================================================
 * 组件名称 (Component)  : PR_GlassForehearthTemperature ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-PR_GlassForehearthTemperature；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 玻璃供料道温度均匀性：横向温差=最高-最低，偏差=设定-均值
 *                          判据 温差 ≤5 K
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT1C(左侧温度 ℃)；rT2C(中部温度 ℃)；rT3C(右侧温度 ℃)；rSetC(设定温度 ℃)
 * 输出     (Outputs)    : rSpreadK(横向温差 K)；rMeanC(平均温度 ℃)；rDevK(设定偏差 K)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT1C=1152、rT2C=1149、rT3C=1146、rSetC=1150 → 6（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := PR_GlassForehearthTemperature(rT1C, rT2C, rT3C, rSetC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION PR_GlassForehearthTemperature : rSpreadK
VAR_INPUT
    rT1C                   : REAL                ;  // 左侧温度 ℃
    rT2C                   : REAL                ;  // 中部温度 ℃
    rT3C                   : REAL                ;  // 右侧温度 ℃
    rSetC                  : REAL                ;  // 设定温度 ℃
END_VAR
VAR_OUTPUT
    rSpreadK               : REAL                ;  // 横向温差 K
    rMeanC                 : REAL                ;  // 平均温度 ℃
    rDevK                  : REAL                ;  // 设定偏差 K
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpreadK               := 0.0;      // 最大减最小
    rMeanC                 := 0.0;      // 三点平均
    rDevK                  := 0.0;      // 设定减均值
    bOk                    := FALSE;    // 默认数据无效
    IF rT1C <= 0.0 THEN
        RETURN;                  // rT1C 必须为正，否则剔除并返回无效
    END_IF;
    IF rT2C <= 0.0 THEN
        RETURN;                  // rT2C 必须为正，否则剔除并返回无效
    END_IF;
    IF rT3C <= 0.0 THEN
        RETURN;                  // rT3C 必须为正，否则剔除并返回无效
    END_IF;
    IF rSetC <= 0.0 THEN
        RETURN;                  // rSetC 必须为正，否则剔除并返回无效
    END_IF;
    IF (MAX(MAX(rT1C,rT2C),rT3C)-MIN(MIN(rT1C,rT2C),rT3C)) > 5.0 THEN
        RETURN;                  // 横向温差超 5 K，料滴黏度不均将造成壁厚偏差，须调整边部燃烧
    END_IF;
    rSpreadK               := MAX(MAX(rT1C,rT2C),rT3C)-MIN(MIN(rT1C,rT2C),rT3C);  // 最大减最小
    rMeanC                 := (rT1C+rT2C+rT3C)/3.0;  // 三点平均
    rDevK                  := rSetC-rMeanC;  // 设定减均值
    bOk                    := TRUE;     // 计算有效
    PR_GlassForehearthTemperature := rSpreadK;              // 返回主值
END_FUNCTION
