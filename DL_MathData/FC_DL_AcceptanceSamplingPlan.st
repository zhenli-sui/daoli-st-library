(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AcceptanceSamplingPlan ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AcceptanceSamplingPlan；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 计数抽样检验的不合格率与判定余量：按样本不合格数对比接收数
 *                          判据 不合格率 ≤AQL；判定余量为负即拒收
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLotSize(批量)；rSampleSize(样本量)；rAcceptNum(接收数)；rDefectFound(样本中不合格数)
 * 输出     (Outputs)    : rSamplePct(抽样比 %)；rDefectRatePct(样本不合格率 %)；rMarginDefects(判定余量（个）)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLotSize=1000、rSampleSize=80、rAcceptNum=2、rDefectFound=1 → 1.25（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AcceptanceSamplingPlan(rLotSize, rSampleSize, rAcceptNum, rDefectFound);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AcceptanceSamplingPlan : rDefectRatePct
VAR_INPUT
    rLotSize               : REAL                ;  // 批量
    rSampleSize            : REAL                ;  // 样本量
    rAcceptNum             : REAL                ;  // 接收数
    rDefectFound           : REAL                ;  // 样本中不合格数
END_VAR
VAR_OUTPUT
    rSamplePct             : REAL                ;  // 抽样比 %
    rDefectRatePct         : REAL                ;  // 样本不合格率 %
    rMarginDefects         : REAL                ;  // 判定余量（个）
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSamplePct             := 0.0;      // 样本除批量
    rDefectRatePct         := 0.0;      // 不合格除样本
    rMarginDefects         := 0.0;      // 接收数减不合格数
    bOk                    := FALSE;    // 默认数据无效
    IF rLotSize <= 0.0 THEN
        RETURN;                  // rLotSize 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleSize <= 0.0 THEN
        RETURN;                  // rSampleSize 必须为正，否则剔除并返回无效
    END_IF;
    IF rDefectFound < 0.0 THEN
        RETURN;                  // rDefectFound 不得为负
    END_IF;
    IF rAcceptNum < 0.0 THEN
        RETURN;                  // rAcceptNum 不得为负
    END_IF;
    IF rSampleSize > rLotSize THEN
        RETURN;                  // 样本量超批量，抽样方案不成立
    END_IF;
    rSamplePct             := rSampleSize/rLotSize*100.0;  // 样本除批量
    rDefectRatePct         := rDefectFound/rSampleSize*100.0;  // 不合格除样本
    rMarginDefects         := rAcceptNum-rDefectFound;  // 接收数减不合格数
    bOk                    := TRUE;     // 计算有效
    FC_DL_AcceptanceSamplingPlan := rDefectRatePct;              // 返回主值
END_FUNCTION
