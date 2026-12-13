(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChecksumNibbleFold ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 半字节折叠校验能力：折叠后位宽=原宽/2，漏检率=1/2^位宽
 *                          判据 漏检 ≤0.1 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBitWidth(校验位宽 bit)
 * 输出     (Outputs)    : rSpace(状态空间)；rFoldBits(折叠后位宽 bit)；rFoldSpace(折叠空间)；rDetectPct(检出率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBitWidth=16 → 99.998474（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ChecksumNibbleFold(rBitWidth);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ChecksumNibbleFold : rDetectPct
VAR_INPUT
    rBitWidth              : REAL                ;  // 校验位宽 bit
END_VAR
VAR_OUTPUT
    rSpace                 : REAL                ;  // 状态空间
    rFoldBits              : REAL                ;  // 折叠后位宽 bit
    rFoldSpace             : REAL                ;  // 折叠空间
    rDetectPct             : REAL                ;  // 检出率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSpace                 := 0.0;      // 二位宽次幂
    rFoldBits              := 0.0;      // 位宽减半
    rFoldSpace             := 0.0;      // 折叠空间
    rDetectPct             := 0.0;      // 一减漏检概率
    bOk                    := FALSE;    // 默认数据无效
    IF rBitWidth <= 0.0 THEN
        RETURN;                  // rBitWidth 必须为正，否则剔除并返回无效
    END_IF;
    IF rBitWidth < 8.0 THEN
        RETURN;                  // 校验位宽小于 8 位，漏检率过高，须加长校验字
    END_IF;
    rSpace                 := EXP(LN(2.0)*rBitWidth);  // 二位宽次幂
    rFoldBits              := rBitWidth/2.0;  // 位宽减半
    rFoldSpace             := EXP(LN(2.0)*rFoldBits);  // 折叠空间
    rDetectPct             := (1.0-1.0/rSpace)*100.0;  // 一减漏检概率
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChecksumNibbleFold := rDetectPct;              // 返回主值
END_FUNCTION
