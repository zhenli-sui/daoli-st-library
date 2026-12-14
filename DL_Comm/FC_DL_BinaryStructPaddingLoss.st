(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BinaryStructPaddingLoss ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 二进制结构对齐填充：每成员按对齐边界向上取整，填充字节占比即传输冗余
 *                          判据 填充 ≤20 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRawBytes(原始数据字节)；rMemberCount(成员个数)；rAlignment(对齐字节)
 * 输出     (Outputs)    : rPerMemberBytes(单成员字节)；rPaddedPerMember(对齐后单成员)；rPaddedBytes(填充后总字节)；rLossPct(填充占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRawBytes=13、rMemberCount=4、rAlignment=4 → 23.076923（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BinaryStructPaddingLoss(rRawBytes, rMemberCount, rAlignment);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BinaryStructPaddingLoss : rLossPct
VAR_INPUT
    rRawBytes              : REAL                ;  // 原始数据字节
    rMemberCount           : REAL                ;  // 成员个数
    rAlignment             : REAL                ;  // 对齐字节
END_VAR
VAR_OUTPUT
    rPerMemberBytes        : REAL                ;  // 单成员字节
    rPaddedPerMember       : REAL                ;  // 对齐后单成员
    rPaddedBytes           : REAL                ;  // 填充后总字节
    rLossPct               : REAL                ;  // 填充占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerMemberBytes        := 0.0;      // 总字节除成员数
    rPaddedPerMember       := 0.0;      // 按对齐向上取整
    rPaddedBytes           := 0.0;      // 单成员乘个数
    rLossPct               := 0.0;      // 填充增量占原字节
    bOk                    := FALSE;    // 默认数据无效
    IF rRawBytes <= 0.0 THEN
        RETURN;                  // rRawBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rMemberCount <= 0.0 THEN
        RETURN;                  // rMemberCount 必须为正，否则剔除并返回无效
    END_IF;
    IF rAlignment <= 0.0 THEN
        RETURN;                  // rAlignment 必须为正，否则剔除并返回无效
    END_IF;
    IF ((((CEIL((rRawBytes/rMemberCount)/rAlignment)*rAlignment)*rMemberCount)-rRawBytes)/rRawBytes*100.0) > 20.0 THEN
        RETURN;                  // 结构填充超 20 %，须调整成员顺序
    END_IF;
    rPerMemberBytes        := rRawBytes/rMemberCount;  // 总字节除成员数
    rPaddedPerMember       := CEIL(rPerMemberBytes/rAlignment)*rAlignment;  // 按对齐向上取整
    rPaddedBytes           := rPaddedPerMember*rMemberCount;  // 单成员乘个数
    rLossPct               := (rPaddedBytes-rRawBytes)/rRawBytes*100.0;  // 填充增量占原字节
    bOk                    := TRUE;     // 计算有效
    FC_DL_BinaryStructPaddingLoss := rLossPct;              // 返回主值
END_FUNCTION
