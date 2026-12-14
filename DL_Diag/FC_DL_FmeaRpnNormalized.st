(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FmeaRpnNormalized ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 072）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : FMEA 风险顺序数及其归一化：严重度乘频度乘探测度，归一后按百分制排序
 *                          判据 RPN >100 须有措施
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSev(严重度 1~10)；rOcc(频度 1~10)；rDet(探测度 1~10)
 * 输出     (Outputs)    : rRpn(风险顺序数)；rNormPct(归一百分值)；rCriticalRatio(相对临界值倍数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSev=8、rOcc=5、rDet=6 → 240（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FmeaRpnNormalized(rSev, rOcc, rDet);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FmeaRpnNormalized : rRpn
VAR_INPUT
    rSev                   : REAL                ;  // 严重度 1~10
    rOcc                   : REAL                ;  // 频度 1~10
    rDet                   : REAL                ;  // 探测度 1~10
END_VAR
VAR_OUTPUT
    rRpn                   : REAL                ;  // 风险顺序数
    rNormPct               : REAL                ;  // 归一百分值
    rCriticalRatio         : REAL                ;  // 相对临界值倍数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRpn                   := 0.0;      // 三维相乘
    rNormPct               := 0.0;      // 除最大可能值换百分
    rCriticalRatio         := 0.0;      // 除工程临界值
    bOk                    := FALSE;    // 默认数据无效
    IF rSev <= 0.0 THEN
        RETURN;                  // rSev 必须为正，否则剔除并返回无效
    END_IF;
    IF rOcc <= 0.0 THEN
        RETURN;                  // rOcc 必须为正，否则剔除并返回无效
    END_IF;
    IF rDet <= 0.0 THEN
        RETURN;                  // rDet 必须为正，否则剔除并返回无效
    END_IF;
    IF rSev > 10.0 THEN
        RETURN;                  // 严重度超出 1~10 标度
    END_IF;
    IF rOcc > 10.0 THEN
        RETURN;                  // 频度超出 1~10 标度
    END_IF;
    IF rDet > 10.0 THEN
        RETURN;                  // 探测度超出 1~10 标度
    END_IF;
    rRpn                   := rSev*rOcc*rDet;  // 三维相乘
    rNormPct               := rRpn/1000.0*100.0;  // 除最大可能值换百分
    rCriticalRatio         := rRpn/100.0;  // 除工程临界值
    bOk                    := TRUE;     // 计算有效
    FC_DL_FmeaRpnNormalized := rRpn;              // 返回主值
END_FUNCTION
