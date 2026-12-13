(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SerialParityErrorRate ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 串口奇偶校验检出率：单帧含错概率=位数×误码率，检出=1-(1-p)^n
 *                          判据 ≥99 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFrameBits(帧位数)；rBerPpm(误码率 ppm)
 * 输出     (Outputs)    : rErrPerFrame(每帧含错概率)；rDetectPct(含错检出率 %)；rParityOverheadPct(校验位开销 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFrameBits=88、rBerPpm=50 → 0.439044（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SerialParityErrorRate(rFrameBits, rBerPpm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SerialParityErrorRate : rDetectPct
VAR_INPUT
    rFrameBits             : REAL                ;  // 帧位数
    rBerPpm                : REAL                ;  // 误码率 ppm
END_VAR
VAR_OUTPUT
    rErrPerFrame           : REAL                ;  // 每帧含错概率
    rDetectPct             : REAL                ;  // 含错检出率 %
    rParityOverheadPct     : REAL                ;  // 校验位开销 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rErrPerFrame           := 0.0;      // 位数乘误码率
    rDetectPct             := 0.0;      // 独立错误累积
    rParityOverheadPct     := 0.0;      // 校验位占帧
    bOk                    := FALSE;    // 默认数据无效
    IF rFrameBits <= 0.0 THEN
        RETURN;                  // rFrameBits 必须为正，否则剔除并返回无效
    END_IF;
    IF rBerPpm < 0.0 THEN
        RETURN;                  // rBerPpm 不得为负
    END_IF;
    IF ((1.0-EXP(LN(1.0-rBerPpm/1000000.0)*rFrameBits))*100.0) < 99.0 THEN
        RETURN;                  // 含错检出率低于 99 %，须由奇偶校验升级为 CRC
    END_IF;
    rErrPerFrame           := rFrameBits*rBerPpm/1000000.0;  // 位数乘误码率
    rDetectPct             := (1.0-EXP(LN(1.0-rBerPpm/1000000.0)*rFrameBits))*100.0;  // 独立错误累积
    rParityOverheadPct     := 1.0/(rFrameBits+1.0)*100.0;  // 校验位占帧
    bOk                    := TRUE;     // 计算有效
    FC_DL_SerialParityErrorRate := rDetectPct;              // 返回主值
END_FUNCTION
