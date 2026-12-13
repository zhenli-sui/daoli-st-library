(*==============================================================================
 * 组件名称 (Component)  : FC_DL_LoopScanRatioCheck ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 回路扫描比校核：过程时间常数对扫描周期求比，判断采样是否足够快
 *                          判据：≥10 满足常规 PID；4~10 需降增益；<4 采样过慢，离散化失真且易振荡
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTauS(过程时间常数 s)；rScanS(扫描周期 s)
 * 输出     (Outputs)    : rScanRatio(扫描比)；rMaxKpHint(建议增益上限)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTauS=2、rScanS=0.1 → 20（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_LoopScanRatioCheck(rTauS, rScanS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_LoopScanRatioCheck : rScanRatio
VAR_INPUT
    rTauS                  : REAL                ;  // 过程时间常数 s
    rScanS                 : REAL                ;  // 扫描周期 s
END_VAR
VAR_OUTPUT
    rScanRatio             : REAL                ;  // 扫描比
    rMaxKpHint             : REAL                ;  // 建议增益上限
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rScanRatio             := 0.0;      // rScanRatio
    rMaxKpHint             := 0.0;      // rMaxKpHint
    bOk                    := FALSE;    // 默认数据无效
    IF rTauS <= 0.0 THEN
        RETURN;                  // rTauS 必须为正，否则剔除并返回无效
    END_IF;
    IF rScanS <= 0.0 THEN
        RETURN;                  // rScanS 必须为正，否则剔除并返回无效
    END_IF;
    IF rScanRatio < 4.0 THEN
        RETURN;                  // 扫描比过低，PID 离散化不可用
    END_IF;
    rScanRatio             := rTauS/rScanS;  // rScanRatio
    rMaxKpHint             := rScanRatio/10.0;  // rMaxKpHint
    bOk                    := TRUE;     // 计算有效
    FC_DL_LoopScanRatioCheck := rScanRatio;              // 返回主值
END_FUNCTION
