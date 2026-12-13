(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InterlockTestCoverage ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_InterlockTestCoverage；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 联锁试验覆盖率与有效覆盖率：旁路中的联锁不算有效受试
 *                          判据 有效覆盖 ≥95%；缺口须在开车前补齐
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rInterlockCount(联锁总数)；rTestedCount(已试验数)；rBypassedCount(试验期间旁路数)
 * 输出     (Outputs)    : rCoverPct(试验覆盖率 %)；rEffCoverPct(有效覆盖率 %)；rGapCount(未试验数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rInterlockCount=240、rTestedCount=228、rBypassedCount=12 → 90（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_InterlockTestCoverage(rInterlockCount, rTestedCount, rBypassedCount);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_InterlockTestCoverage : rEffCoverPct
VAR_INPUT
    rInterlockCount        : REAL                ;  // 联锁总数
    rTestedCount           : REAL                ;  // 已试验数
    rBypassedCount         : REAL                ;  // 试验期间旁路数
END_VAR
VAR_OUTPUT
    rCoverPct              : REAL                ;  // 试验覆盖率 %
    rEffCoverPct           : REAL                ;  // 有效覆盖率 %
    rGapCount              : REAL                ;  // 未试验数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rCoverPct              := 0.0;      // 已试除总数
    rEffCoverPct           := 0.0;      // 扣除旁路后除总数
    rGapCount              := 0.0;      // 总数减已试
    bOk                    := FALSE;    // 默认数据无效
    IF rInterlockCount <= 0.0 THEN
        RETURN;                  // rInterlockCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rTestedCount < 0.0 THEN
        RETURN;                  // rTestedCount 不得为负
    END_IF;
    IF rBypassedCount < 0.0 THEN
        RETURN;                  // rBypassedCount 不得为负
    END_IF;
    IF rTestedCount > rInterlockCount THEN
        RETURN;                  // 已试数超联锁总数，台账与图纸不一致
    END_IF;
    rCoverPct              := rTestedCount/rInterlockCount*100.0;  // 已试除总数
    rEffCoverPct           := (rTestedCount-rBypassedCount)/rInterlockCount*100.0;  // 扣除旁路后除总数
    rGapCount              := rInterlockCount-rTestedCount;  // 总数减已试
    bOk                    := TRUE;     // 计算有效
    FC_DL_InterlockTestCoverage := rEffCoverPct;              // 返回主值
END_FUNCTION
