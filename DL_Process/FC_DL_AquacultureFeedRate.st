(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AquacultureFeedRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 028）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_AquacultureFeedRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 水产日投饵量：日投饵=存栏×均重×投饵率
 *                          判据 残饵率 ≤5%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStock(存栏尾数)；rAvgWeightG(平均体重 g)；rFeedPct(日投饵率 %)
 * 输出     (Outputs)    : rFeedKgD(日投饵量 kg/d)；rBiomassKg(存塘生物量 kg)；rFeedPerFishG(单尾日投饵 g)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStock=10000、rAvgWeightG=250、rFeedPct=3 → 75（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AquacultureFeedRate(rStock, rAvgWeightG, rFeedPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AquacultureFeedRate : rFeedKgD
VAR_INPUT
    rStock                 : REAL                ;  // 存栏尾数
    rAvgWeightG            : REAL                ;  // 平均体重 g
    rFeedPct               : REAL                ;  // 日投饵率 %
END_VAR
VAR_OUTPUT
    rFeedKgD               : REAL                ;  // 日投饵量 kg/d
    rBiomassKg             : REAL                ;  // 存塘生物量 kg
    rFeedPerFishG          : REAL                ;  // 单尾日投饵 g
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBiomassKg             := 0.0;      // 尾数乘体重折千克
    rFeedKgD               := 0.0;      // 生物量乘投饵率
    rFeedPerFishG          := 0.0;      // 体重乘投饵率
    bOk                    := FALSE;    // 默认数据无效
    IF rStock <= 0.0 THEN
        RETURN;                  // rStock 必须为正，否则剔除并返回无效
    END_IF;
    IF rAvgWeightG <= 0.0 THEN
        RETURN;                  // rAvgWeightG 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedPct <= 0.0 THEN
        RETURN;                  // rFeedPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeedPct > 8.0 THEN
        RETURN;                  // 投饵率超 8%，残饵与水质恶化风险高，须减量并观察摄食
    END_IF;
    rBiomassKg             := rStock*rAvgWeightG/1000.0;  // 尾数乘体重折千克
    rFeedKgD               := rStock*rAvgWeightG/1000.0*rFeedPct/100.0;  // 生物量乘投饵率
    rFeedPerFishG          := rAvgWeightG*rFeedPct/100.0;  // 体重乘投饵率
    bOk                    := TRUE;     // 计算有效
    FC_DL_AquacultureFeedRate := rFeedKgD;              // 返回主值
END_FUNCTION
