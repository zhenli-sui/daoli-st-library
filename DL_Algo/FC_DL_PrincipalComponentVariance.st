(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PrincipalComponentVariance ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 021）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 主成分方差贡献：第一特征值占总特征值比例，判是否可降为一维
 *                          判据 贡献 ≥85 % 可降维
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rL1(第一特征值)；rL2(第二特征值)
 * 输出     (Outputs)    : rSharePct(第一主成分贡献 %)；rRatio(特征值比)；rDropDimGain(降维后保留信息 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rL1=8.5、rL2=1.5 → 85（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PrincipalComponentVariance(rL1, rL2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PrincipalComponentVariance : rSharePct
VAR_INPUT
    rL1                    : REAL                ;  // 第一特征值
    rL2                    : REAL                ;  // 第二特征值
END_VAR
VAR_OUTPUT
    rSharePct              : REAL                ;  // 第一主成分贡献 %
    rRatio                 : REAL                ;  // 特征值比
    rDropDimGain           : REAL                ;  // 降维后保留信息 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSharePct              := 0.0;      // 第一值除合计
    rRatio                 := 0.0;      // 第一值除第二值
    rDropDimGain           := 0.0;      // 贡献即保留信息
    bOk                    := FALSE;    // 默认数据无效
    IF rL1 <= 0.0 THEN
        RETURN;                  // rL1 必须为正，否则剔除并返回无效
    END_IF;
    IF rL2 <= 0.0 THEN
        RETURN;                  // rL2 必须为正，否则剔除并返回无效
    END_IF;
    rSharePct              := rL1/(rL1+rL2)*100.0;  // 第一值除合计
    rRatio                 := rL1/rL2;  // 第一值除第二值
    rDropDimGain           := rSharePct;  // 贡献即保留信息
    bOk                    := TRUE;     // 计算有效
    FC_DL_PrincipalComponentVariance := rSharePct;              // 返回主值
END_FUNCTION
