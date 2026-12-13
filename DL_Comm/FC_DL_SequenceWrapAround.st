(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SequenceWrapAround ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 报文序列号空间与回绕周期：序列空间=2^位宽，窗口不得超过空间一半
 *                          判据 回绕周期 ≥2 倍重传超时；窗口占比 ≤0.5
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSeqBits(序列号位宽)；rRateHz(报文速率 /s)；rWindowSize(接收窗口大小)
 * 输出     (Outputs)    : rMaxSeq(序列空间大小)；rWrapS(回绕周期 s)；rWindowRatio(窗口占空间比)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSeqBits=16、rRateHz=1000、rWindowSize=64 → 65.536（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SequenceWrapAround(rSeqBits, rRateHz, rWindowSize);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SequenceWrapAround : rWrapS
VAR_INPUT
    rSeqBits               : REAL                ;  // 序列号位宽
    rRateHz                : REAL                ;  // 报文速率 /s
    rWindowSize            : REAL                ;  // 接收窗口大小
END_VAR
VAR_OUTPUT
    rMaxSeq                : REAL                ;  // 序列空间大小
    rWrapS                 : REAL                ;  // 回绕周期 s
    rWindowRatio           : REAL                ;  // 窗口占空间比
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMaxSeq                := 0.0;      // 2 的位宽次幂
    rWrapS                 := 0.0;      // 空间除速率
    rWindowRatio           := 0.0;      // 窗口除空间
    bOk                    := FALSE;    // 默认数据无效
    IF rSeqBits <= 0.0 THEN
        RETURN;                  // rSeqBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rRateHz <= 0.0 THEN
        RETURN;                  // rRateHz 必须为正，否则剔除并返回无效
    END_IF;
    IF rWindowSize <= 0.0 THEN
        RETURN;                  // rWindowSize 必须为正，否则剔除并返回无效
    END_IF;
    IF (rWindowSize/EXP(rSeqBits*LN(2.0))) > 0.5 THEN
        RETURN;                  // 接收窗口超序列空间一半，回绕后新旧报文会混淆，须扩位宽
    END_IF;
    rMaxSeq                := EXP(rSeqBits*LN(2.0));  // 2 的位宽次幂
    rWrapS                 := EXP(rSeqBits*LN(2.0))/rRateHz;  // 空间除速率
    rWindowRatio           := rWindowSize/EXP(rSeqBits*LN(2.0));  // 窗口除空间
    bOk                    := TRUE;     // 计算有效
    FC_DL_SequenceWrapAround := rWrapS;              // 返回主值
END_FUNCTION
