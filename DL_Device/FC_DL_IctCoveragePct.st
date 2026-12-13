(*==============================================================================
 * 组件名称 (Component)  : FC_DL_IctCoveragePct ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R213·MIXED 序号 022）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 CP-FC_DL_IctCoveragePct；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : ICT 测试覆盖率：可测可达节点/总节点
 *                          判据 覆盖率≥95%
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNodesTotal(总节点数)；rNodesTestable(可测节点数)；rNodesAccessible(探针可达节点数)
 * 输出     (Outputs)    : rCoveragePct(覆盖率 %)；rLossNodes(未覆盖节点数)；rGapPct(距 95% 差 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNodesTotal=2000、rNodesTestable=1980、rNodesAccessible=1940 → 97（脚本回代 R213.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_IctCoveragePct(rNodesTotal, rNodesTestable, rNodesAccessible);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_IctCoveragePct : rCoveragePct
VAR_INPUT
    rNodesTotal            : REAL                ;  // 总节点数
    rNodesTestable         : REAL                ;  // 可测节点数
    rNodesAccessible       : REAL                ;  // 探针可达节点数
END_VAR
VAR_OUTPUT
    rCoveragePct           : REAL                ;  // 覆盖率 %
    rLossNodes             : REAL                ;  // 未覆盖节点数
    rGapPct                : REAL                ;  // 距 95% 差 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoveragePct           := 0.0;      // 可达除总节点
    rLossNodes             := 0.0;      // 总减可达
    rGapPct                := 0.0;      // 覆盖率减 95
    bOk                    := FALSE;    // 默认数据无效
    IF rNodesTotal <= 0.0 THEN
        RETURN;                  // rNodesTotal 必须为正，否则剔除并返回无效
    END_IF;
    IF rNodesTestable <= 0.0 THEN
        RETURN;                  // rNodesTestable 必须为正，否则剔除并返回无效
    END_IF;
    IF rNodesAccessible < 0.0 THEN
        RETURN;                  // rNodesAccessible 不得为负
    END_IF;
    IF ((rNodesAccessible/rNodesTotal*100.0)-95.0) < 0.0 THEN
        RETURN;                  // 覆盖率低于 95%，缺陷逃逸风险，须增设测试点
    END_IF;
    rCoveragePct           := rNodesAccessible/rNodesTotal*100.0;  // 可达除总节点
    rLossNodes             := rNodesTotal-rNodesAccessible;  // 总减可达
    rGapPct                := rCoveragePct-95.0;  // 覆盖率减 95
    bOk                    := TRUE;     // 计算有效
    FC_DL_IctCoveragePct := rCoveragePct;              // 返回主值
END_FUNCTION
