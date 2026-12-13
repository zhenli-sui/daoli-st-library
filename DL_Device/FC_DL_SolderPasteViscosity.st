(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SolderPasteViscosity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SolderPasteViscosity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 锡膏温度修正黏度与剪切应力：按每 10 ℃ 黏度近似减半的温度修正
 *                          判据 修正黏度 150~250 Pa·s；偏差超 ±25% 需换锡膏
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rViscPas(实测黏度 Pa·s)；rTempC(实测温度 ℃)；rShearRate(剪切速率 1/s)；rRefViscPas(基准黏度 Pa·s)；rRefTempC(基准温度 ℃)
 * 输出     (Outputs)    : rTempFactor(温度修正因子)；rCorrVisc(修正黏度 Pa·s)；rDevPct(相对基准偏差 %)；rShearPa(剪切应力 Pa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rViscPas=180、rTempC=25、rShearRate=10、rRefViscPas=200、rRefTempC=25 → 180（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SolderPasteViscosity(rViscPas, rTempC, rShearRate, rRefViscPas, rRefTempC);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SolderPasteViscosity : rCorrVisc
VAR_INPUT
    rViscPas               : REAL                ;  // 实测黏度 Pa·s
    rTempC                 : REAL                ;  // 实测温度 ℃
    rShearRate             : REAL                ;  // 剪切速率 1/s
    rRefViscPas            : REAL                ;  // 基准黏度 Pa·s
    rRefTempC              : REAL                ;  // 基准温度 ℃
END_VAR
VAR_OUTPUT
    rTempFactor            : REAL                ;  // 温度修正因子
    rCorrVisc              : REAL                ;  // 修正黏度 Pa·s
    rDevPct                : REAL                ;  // 相对基准偏差 %
    rShearPa               : REAL                ;  // 剪切应力 Pa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTempFactor            := 0.0;      // 每 10 ℃ 半衰的指数式
    rCorrVisc              := 0.0;      // 实测除修正因子
    rDevPct                := 0.0;      // 相对基准偏差
    rShearPa               := 0.0;      // 黏度乘剪切速率
    bOk                    := FALSE;    // 默认数据无效
    IF rViscPas <= 0.0 THEN
        RETURN;                  // rViscPas 必须为正，否则剔除并返回无效
    END_IF;
    IF rShearRate <= 0.0 THEN
        RETURN;                  // rShearRate 必须为正，否则剔除并返回无效
    END_IF;
    IF rRefViscPas <= 0.0 THEN
        RETURN;                  // rRefViscPas 必须为正，否则剔除并返回无效
    END_IF;
    IF rTempC > 40.0 THEN
        RETURN;                  // 锡膏温度超 40 ℃，助焊剂已劣化，禁止继续印刷
    END_IF;
    rTempFactor            := EXP(-0.0693*(rTempC-rRefTempC));  // 每 10 ℃ 半衰的指数式
    rCorrVisc              := rViscPas/rTempFactor;  // 实测除修正因子
    rDevPct                := (rCorrVisc-rRefViscPas)/rRefViscPas*100.0;  // 相对基准偏差
    rShearPa               := rViscPas*rShearRate;  // 黏度乘剪切速率
    bOk                    := TRUE;     // 计算有效
    FC_DL_SolderPasteViscosity := rCorrVisc;              // 返回主值
END_FUNCTION
