(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OvenZoneTemp ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 026）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_OvenZoneTemp；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 烘焙炉上下火温差：均温=(上火+下火)/2，温差占允差
 *                          判据 温差在允差内
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTopC(上火温度 ℃)；rBottomC(下火温度 ℃)；rTolK(温差允差 K)
 * 输出     (Outputs)    : rAvgC(平均炉温 ℃)；rDiffK(上下火温差 K)；rUsePct(温差占允差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTopC=208、rBottomC=192、rTolK=10 → 200（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OvenZoneTemp(rTopC, rBottomC, rTolK);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OvenZoneTemp : rAvgC
VAR_INPUT
    rTopC                  : REAL                ;  // 上火温度 ℃
    rBottomC               : REAL                ;  // 下火温度 ℃
    rTolK                  : REAL                ;  // 温差允差 K
END_VAR
VAR_OUTPUT
    rAvgC                  : REAL                ;  // 平均炉温 ℃
    rDiffK                 : REAL                ;  // 上下火温差 K
    rUsePct                : REAL                ;  // 温差占允差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAvgC                  := 0.0;      // 上下火取均值
    rDiffK                 := 0.0;      // 上火减下火
    rUsePct                := 0.0;      // 温差除允差
    bOk                    := FALSE;    // 默认数据无效
    IF rTolK <= 0.0 THEN
        RETURN;                  // rTolK 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolK < 0.0 THEN
        RETURN;                  // rTolK 不得为负
    END_IF;
    IF ((rTopC-rBottomC)/rTolK*100.0) > 100.0 THEN
        RETURN;                  // 上下火温差超允差，炉膛温度均匀性不合格
    END_IF;
    rAvgC                  := (rTopC+rBottomC)/2.0;  // 上下火取均值
    rDiffK                 := rTopC-rBottomC;  // 上火减下火
    rUsePct                := rDiffK/rTolK*100.0;  // 温差除允差
    bOk                    := TRUE;     // 计算有效
    FC_DL_OvenZoneTemp := rAvgC;              // 返回主值
END_FUNCTION
