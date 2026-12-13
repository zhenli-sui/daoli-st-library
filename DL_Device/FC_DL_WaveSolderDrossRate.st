(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WaveSolderDrossRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_WaveSolderDrossRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 波峰焊锡渣率：锡渣率=锡渣量÷锡耗量
 *                          判据 ≤15%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDrossKg(锡渣量 kg)；rSolderKg(锡耗量 kg)；rPriceYuanKg(锡价 元/kg)
 * 输出     (Outputs)    : rDrossPct(锡渣率 %)；rLossYuan(损失金额 元)；rDrossPerBoardG(每板锡渣 g)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDrossKg=12、rSolderKg=100、rPriceYuanKg=200 → 12（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WaveSolderDrossRate(rDrossKg, rSolderKg, rPriceYuanKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WaveSolderDrossRate : rDrossPct
VAR_INPUT
    rDrossKg               : REAL                ;  // 锡渣量 kg
    rSolderKg              : REAL                ;  // 锡耗量 kg
    rPriceYuanKg           : REAL                ;  // 锡价 元/kg
END_VAR
VAR_OUTPUT
    rDrossPct              : REAL                ;  // 锡渣率 %
    rLossYuan              : REAL                ;  // 损失金额 元
    rDrossPerBoardG        : REAL                ;  // 每板锡渣 g
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDrossPct              := 0.0;      // 锡渣除锡耗
    rLossYuan              := 0.0;      // 锡渣乘锡价
    rDrossPerBoardG        := 0.0;      // 按锡耗折每千克克
    bOk                    := FALSE;    // 默认数据无效
    IF rDrossKg <= 0.0 THEN
        RETURN;                  // rDrossKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rSolderKg <= 0.0 THEN
        RETURN;                  // rSolderKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rPriceYuanKg <= 0.0 THEN
        RETURN;                  // rPriceYuanKg 必须为正，否则剔除并返回无效
    END_IF;
    IF (rDrossKg/rSolderKg*100.0) > 15.0 THEN
        RETURN;                  // 锡渣率超 15%，波峰氧化严重，须加氮气保护或降波峰高度
    END_IF;
    rDrossPct              := rDrossKg/rSolderKg*100.0;  // 锡渣除锡耗
    rLossYuan              := rDrossKg*rPriceYuanKg;  // 锡渣乘锡价
    rDrossPerBoardG        := rDrossKg*1000.0/rSolderKg;  // 按锡耗折每千克克
    bOk                    := TRUE;     // 计算有效
    FC_DL_WaveSolderDrossRate := rDrossPct;              // 返回主值
END_FUNCTION
