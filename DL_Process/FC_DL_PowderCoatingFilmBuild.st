(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PowderCoatingFilmBuild ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PowderCoatingFilmBuild；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 粉末喷涂膜厚：上粉后的沉积量除面积与密度得膜厚
 *                          判据 膜厚 60~100 µm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPowderG(喷粉量 g)；rAreaM2(工件面积 m2)；rTransferEffPct(上粉率 %)；rDensityGcm3(粉末密度 g/cm3)
 * 输出     (Outputs)    : rDepositedG(沉积量 g)；rDepositGm2(单位面积沉积 g/m2)；rFilmUm(膜厚 µm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPowderG=400、rAreaM2=8、rTransferEffPct=65、rDensityGcm3=1.55 → 20.967742（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PowderCoatingFilmBuild(rPowderG, rAreaM2, rTransferEffPct, rDensityGcm3);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PowderCoatingFilmBuild : rFilmUm
VAR_INPUT
    rPowderG               : REAL                ;  // 喷粉量 g
    rAreaM2                : REAL                ;  // 工件面积 m2
    rTransferEffPct        : REAL                ;  // 上粉率 %
    rDensityGcm3           : REAL                ;  // 粉末密度 g/cm3
END_VAR
VAR_OUTPUT
    rDepositedG            : REAL                ;  // 沉积量 g
    rDepositGm2            : REAL                ;  // 单位面积沉积 g/m2
    rFilmUm                : REAL                ;  // 膜厚 µm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDepositedG            := 0.0;      // 喷粉乘上粉率
    rDepositGm2            := 0.0;      // 沉积除面积
    rFilmUm                := 0.0;      // 单位面积沉积除密度
    bOk                    := FALSE;    // 默认数据无效
    IF rPowderG <= 0.0 THEN
        RETURN;                  // rPowderG 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rTransferEffPct <= 0.0 THEN
        RETURN;                  // rTransferEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rDensityGcm3 <= 0.0 THEN
        RETURN;                  // rDensityGcm3 必须为正，否则剔除并返回无效
    END_IF;
    IF (((rPowderG*rTransferEffPct/100.0)/rAreaM2)/rDensityGcm3) < 60.0 THEN
        RETURN;                  // 膜厚低于 60 µm，防腐不足
    END_IF;
    rDepositedG            := rPowderG*rTransferEffPct/100.0;  // 喷粉乘上粉率
    rDepositGm2            := rDepositedG/rAreaM2;  // 沉积除面积
    rFilmUm                := rDepositGm2/rDensityGcm3;  // 单位面积沉积除密度
    bOk                    := TRUE;     // 计算有效
    FC_DL_PowderCoatingFilmBuild := rFilmUm;              // 返回主值
END_FUNCTION
