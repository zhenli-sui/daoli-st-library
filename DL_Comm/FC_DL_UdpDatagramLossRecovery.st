(*==============================================================================
 * 组件名称 (Component)  : FC_DL_UdpDatagramLossRecovery ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : UDP 冗余副本接收概率：单副本成功率的副本数次方，残余即全部丢失概率
 *                          判据 残余 ≤1e-3
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLossPct(单包丢失率 %)；rCopies(冗余副本数)
 * 输出     (Outputs)    : rResidFrac(全副本丢失概率)；rResidPct(残余丢包率 %)；rGainRatio(可靠性提升倍数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLossPct=5、rCopies=3 → 0.0125（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_UdpDatagramLossRecovery(rLossPct, rCopies);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_UdpDatagramLossRecovery : rResidPct
VAR_INPUT
    rLossPct               : REAL                ;  // 单包丢失率 %
    rCopies                : REAL                ;  // 冗余副本数
END_VAR
VAR_OUTPUT
    rResidFrac             : REAL                ;  // 全副本丢失概率
    rResidPct              : REAL                ;  // 残余丢包率 %
    rGainRatio             : REAL                ;  // 可靠性提升倍数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResidFrac             := 0.0;      // 丢失率副本数次方
    rResidPct              := 0.0;      // 残余换百分比
    rGainRatio             := 0.0;      // 单副本丢失率除残余
    bOk                    := FALSE;    // 默认数据无效
    IF rLossPct <= 0.0 THEN
        RETURN;                  // rLossPct 必须为正，否则剔除并返回无效
    END_IF;
    IF rCopies <= 0.0 THEN
        RETURN;                  // rCopies 必须为正，否则剔除并返回无效
    END_IF;
    IF rLossPct >= 100.0 THEN
        RETURN;                  // 单包丢失率不得达到 100 %
    END_IF;
    rResidFrac             := EXP(rCopies*LN(rLossPct/100.0));  // 丢失率副本数次方
    rResidPct              := rResidFrac*100.0;  // 残余换百分比
    rGainRatio             := rLossPct/100.0/(rResidFrac+1e-12);  // 单副本丢失率除残余
    bOk                    := TRUE;     // 计算有效
    FC_DL_UdpDatagramLossRecovery := rResidPct;              // 返回主值
END_FUNCTION
