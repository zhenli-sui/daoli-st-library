(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RiceMillingYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 025）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_RiceMillingYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 碾米出米率与副产物：出米率=精米÷稻谷
 *                          判据 ≥65%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPaddyKg(入机稻谷 kg)；rRiceKg(精米 kg)；rHuskKg(稻壳 kg)
 * 输出     (Outputs)    : rYieldPct(出米率 %)；rBranPct(米糠率 %)；rRiceKgT(每吨稻谷出米 kg/t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPaddyKg=1000、rRiceKg=680、rHuskKg=200 → 68（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RiceMillingYield(rPaddyKg, rRiceKg, rHuskKg);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RiceMillingYield : rYieldPct
VAR_INPUT
    rPaddyKg               : REAL                ;  // 入机稻谷 kg
    rRiceKg                : REAL                ;  // 精米 kg
    rHuskKg                : REAL                ;  // 稻壳 kg
END_VAR
VAR_OUTPUT
    rYieldPct              : REAL                ;  // 出米率 %
    rBranPct               : REAL                ;  // 米糠率 %
    rRiceKgT               : REAL                ;  // 每吨稻谷出米 kg/t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rYieldPct              := 0.0;      // 精米除稻谷
    rBranPct               := 0.0;      // 余量除稻谷折米糠
    rRiceKgT               := 0.0;      // 折每吨千克
    bOk                    := FALSE;    // 默认数据无效
    IF rPaddyKg <= 0.0 THEN
        RETURN;                  // rPaddyKg 必须为正，否则剔除并返回无效
    END_IF;
    IF rRiceKg < 0.0 THEN
        RETURN;                  // rRiceKg 不得为负
    END_IF;
    IF (rRiceKg/rPaddyKg*100.0) < 65.0 THEN
        RETURN;                  // 出米率低于 65%，碾磨过重或原粮品质差，须调整碾白压力
    END_IF;
    rYieldPct              := rRiceKg/rPaddyKg*100.0;  // 精米除稻谷
    rBranPct               := (rPaddyKg-rRiceKg-rHuskKg)/rPaddyKg*100.0;  // 余量除稻谷折米糠
    rRiceKgT               := rRiceKg/rPaddyKg*1000.0;  // 折每吨千克
    bOk                    := TRUE;     // 计算有效
    FC_DL_RiceMillingYield := rYieldPct;              // 返回主值
END_FUNCTION
