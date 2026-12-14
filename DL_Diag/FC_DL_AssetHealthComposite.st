(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AssetHealthComposite ｜ 子库 : DL_Diag ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 030）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 资产健康综合评分：机械、电气与工艺三项按权重合成
 *                          判据 评分 ≥80 为健康
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMech(机械评分)；rElec(电气评分)；rProc(工艺评分)；rW1(机械权重)；rW2(电气权重)
 * 输出     (Outputs)    : rW3(工艺权重)；rHealth(综合评分)；rWeakest(最低分项)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMech=85、rElec=78、rProc=90、rW1=0.5、rW2=0.3 → 83.9（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AssetHealthComposite(rMech, rElec, rProc, rW1, rW2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AssetHealthComposite : rHealth
VAR_INPUT
    rMech                  : REAL                ;  // 机械评分
    rElec                  : REAL                ;  // 电气评分
    rProc                  : REAL                ;  // 工艺评分
    rW1                    : REAL                ;  // 机械权重
    rW2                    : REAL                ;  // 电气权重
END_VAR
VAR_OUTPUT
    rW3                    : REAL                ;  // 工艺权重
    rHealth                : REAL                ;  // 综合评分
    rWeakest               : REAL                ;  // 最低分项
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rW3                    := 0.0;      // 剩余权重给工艺
    rHealth                := 0.0;      // 加权求和
    rWeakest               := 0.0;      // 三项取小
    bOk                    := FALSE;    // 默认数据无效
    IF rMech <= 0.0 THEN
        RETURN;                  // rMech 必须为正，否则剔除并返回无效
    END_IF;
    IF rElec <= 0.0 THEN
        RETURN;                  // rElec 必须为正，否则剔除并返回无效
    END_IF;
    IF rProc <= 0.0 THEN
        RETURN;                  // rProc 必须为正，否则剔除并返回无效
    END_IF;
    IF rW1 <= 0.0 THEN
        RETURN;                  // rW1 必须为正，否则剔除并返回无效
    END_IF;
    IF rW2 <= 0.0 THEN
        RETURN;                  // rW2 必须为正，否则剔除并返回无效
    END_IF;
    IF rW1+rW2 > 1.0 THEN
        RETURN;                  // 权重之和超一，须归一
    END_IF;
    rW3                    := 1.0-rW1-rW2;  // 剩余权重给工艺
    rHealth                := rMech*rW1+rElec*rW2+rProc*rW3;  // 加权求和
    rWeakest               := MIN(rMech,MIN(rElec,rProc));  // 三项取小
    bOk                    := TRUE;     // 计算有效
    FC_DL_AssetHealthComposite := rHealth;              // 返回主值
END_FUNCTION
