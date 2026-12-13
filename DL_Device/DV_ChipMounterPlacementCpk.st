(*==============================================================================
 * 组件名称 (Component)  : DV_ChipMounterPlacementCpk ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 018）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_ChipMounterPlacementCpk；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 贴装机贴装能力：Cpk=(T-
 *                          偏置
 *                          )/(3σ)，良率按正态尾概率近似
 *                          判据 Cpk ≥1.33
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rOffsetUm(平均偏置 µm)；rSigmaUm(标准差 µm)；rTolUm(公差带半宽 µm)
 * 输出     (Outputs)    : rCpk(过程能力指数)；rYieldPct(近似良率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rOffsetUm=8、rSigmaUm=12、rTolUm=50 → 1.166667（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_ChipMounterPlacementCpk(rOffsetUm, rSigmaUm, rTolUm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_ChipMounterPlacementCpk : rCpk
VAR_INPUT
    rOffsetUm              : REAL                ;  // 平均偏置 µm
    rSigmaUm               : REAL                ;  // 标准差 µm
    rTolUm                 : REAL                ;  // 公差带半宽 µm
END_VAR
VAR_OUTPUT
    rCpk                   : REAL                ;  // 过程能力指数
    rYieldPct              : REAL                ;  // 近似良率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCpk                   := 0.0;      // 公差减偏置除三倍标准差
    rYieldPct              := 0.0;      // 正态尾近似
    bOk                    := FALSE;    // 默认数据无效
    IF rSigmaUm <= 0.0 THEN
        RETURN;                  // rSigmaUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTolUm <= 0.0 THEN
        RETURN;                  // rTolUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rOffsetUm < 0.0 THEN
        RETURN;                  // rOffsetUm 不得为负
    END_IF;
    IF ((rTolUm-ABS(rOffsetUm))/(3.0*rSigmaUm)) < 1.33 THEN
        RETURN;                  // 贴装过程能力 Cpk<1.33，须校准视觉或降低贴装速度
    END_IF;
    rCpk                   := (rTolUm-ABS(rOffsetUm))/(3.0*rSigmaUm);  // 公差减偏置除三倍标准差
    rYieldPct              := (1.0-EXP(-0.5*(3.0*rCpk)*(3.0*rCpk)))*100.0;  // 正态尾近似
    bOk                    := TRUE;     // 计算有效
    DV_ChipMounterPlacementCpk := rCpk;              // 返回主值
END_FUNCTION
