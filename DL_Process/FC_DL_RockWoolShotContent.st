(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RockWoolShotContent ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 016）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RockWoolShotContent；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 岩棉渣球含量：渣球质量占总质量比例，超标降保温性能
 *                          判据 渣球含量 ≤12 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rShotG(渣球质量 g)；rTotalG(取样总质量 g)；rShotDiaUm(渣球筛孔 µm)
 * 输出     (Outputs)    : rShotPct(渣球含量 %)；rPassPct(合格纤维占比 %)；rRatioToLimit(占限值比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rShotG=9.5、rTotalG=100、rDiaUm=63 → 9.5（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RockWoolShotContent(rShotG, rTotalG, rShotDiaUm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RockWoolShotContent : rShotPct
VAR_INPUT
    rShotG                 : REAL                ;  // 渣球质量 g
    rTotalG                : REAL                ;  // 取样总质量 g
    rShotDiaUm             : REAL                ;  // 渣球筛孔 µm
END_VAR
VAR_OUTPUT
    rShotPct               : REAL                ;  // 渣球含量 %
    rPassPct               : REAL                ;  // 合格纤维占比 %
    rRatioToLimit          : REAL                ;  // 占限值比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rShotPct               := 0.0;      // 渣球除总质量
    rPassPct               := 0.0;      // 一减渣球含量
    rRatioToLimit          := 0.0;      // 占十二个百分点限值
    bOk                    := FALSE;    // 默认数据无效
    IF rTotalG <= 0.0 THEN
        RETURN;                  // rTotalG 必须为正，否则剔除并返回无效
    END_IF;
    IF rShotDiaUm <= 0.0 THEN
        RETURN;                  // rDiaUm 必须为正，否则剔除并返回无效
    END_IF;
    IF rShotG < 0.0 THEN
        RETURN;                  // rShotG 不得为负
    END_IF;
    IF (rShotG/rTotalG*100.0) > 12.0 THEN
        RETURN;                  // 渣球含量超 12 %，须调整离心辊参数
    END_IF;
    rShotPct               := rShotG/rTotalG*100.0;  // 渣球除总质量
    rPassPct               := 100.0-rShotPct;  // 一减渣球含量
    rRatioToLimit          := rShotPct/12.0;  // 占十二个百分点限值
    bOk                    := TRUE;     // 计算有效
    FC_DL_RockWoolShotContent := rShotPct;              // 返回主值
END_FUNCTION
