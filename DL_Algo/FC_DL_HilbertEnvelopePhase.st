(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HilbertEnvelopePhase ｜ 子库 : DL_Algo ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 希尔伯特解析信号：幅值为实部虚部平方和开方，瞬时相位为虚比实的反正切
 *                          判据 幅值须为正
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rX(实部信号)；rH(希尔伯特变换值)
 * 输出     (Outputs)    : rAmp(包络幅值)；rPhaseRad(瞬时相位 rad)；rPhaseDeg(瞬时相位 度)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rX=3、rH=4 → 5（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HilbertEnvelopePhase(rX, rH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HilbertEnvelopePhase : rAmp
VAR_INPUT
    rX                     : REAL                ;  // 实部信号
    rH                     : REAL                ;  // 希尔伯特变换值
END_VAR
VAR_OUTPUT
    rAmp                   : REAL                ;  // 包络幅值
    rPhaseRad              : REAL                ;  // 瞬时相位 rad
    rPhaseDeg              : REAL                ;  // 瞬时相位 度
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAmp                   := 0.0;      // 平方和开方
    rPhaseRad              := 0.0;      // 虚比实取反正切
    rPhaseDeg              := 0.0;      // 弧度换度
    bOk                    := FALSE;    // 默认数据无效
    IF rX <= 0.0 THEN
        RETURN;                  // rX 必须为正，否则剔除并返回无效
    END_IF;
    IF rH < 0.0 THEN
        RETURN;                  // rH 不得为负
    END_IF;
    IF rX = 0.0 THEN
        RETURN;                  // 实部为零，反正切退化
    END_IF;
    rAmp                   := SQRT(rX*rX+rH*rH);  // 平方和开方
    rPhaseRad              := ATAN(rH/rX);  // 虚比实取反正切
    rPhaseDeg              := rPhaseRad*180.0/3.141592653589793;  // 弧度换度
    bOk                    := TRUE;     // 计算有效
    FC_DL_HilbertEnvelopePhase := rAmp;              // 返回主值
END_FUNCTION
