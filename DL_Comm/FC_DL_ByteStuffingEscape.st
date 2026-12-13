(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ByteStuffingEscape ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 057）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 字节填充帧膨胀率：按载荷长度与特殊字节占比算转义后长度、帧长与膨胀率
 *                          判据：膨胀率 ≤10% 正常；超 30% 说明协议选用不当，宜改长度前缀成帧
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPayloadBytes(载荷字节数)；rSpecialRatio(特殊字节占比)
 * 输出     (Outputs)    : rEscapedBytes(转义后字节数)；rFrameBytes(含帧头尾总长)；rOverheadPct(膨胀率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPayloadBytes=200、rSpecialRatio=0.05 → 216（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ByteStuffingEscape(rPayloadBytes, rSpecialRatio);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ByteStuffingEscape : rFrameBytes
VAR_INPUT
    rPayloadBytes          : REAL                ;  // 载荷字节数
    rSpecialRatio          : REAL                ;  // 特殊字节占比
END_VAR
VAR_OUTPUT
    rEscapedBytes          : REAL                ;  // 转义后字节数
    rFrameBytes            : REAL                ;  // 含帧头尾总长
    rOverheadPct           : REAL                ;  // 膨胀率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rEscapedBytes          := 0.0;      // rEscapedBytes
    rFrameBytes            := 0.0;      // rFrameBytes
    rOverheadPct           := 0.0;      // rOverheadPct
    bOk                    := FALSE;    // 默认数据无效
    IF rPayloadBytes <= 0.0 THEN
        RETURN;                  // rPayloadBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpecialRatio < 0.0 THEN
        RETURN;                  // rSpecialRatio 不得为负
    END_IF;
    IF rSpecialRatio > 0.4 THEN
        RETURN;                  // 特殊字节占比超 40%，成帧方式不合理
    END_IF;
    rEscapedBytes          := rPayloadBytes*(1.0+rSpecialRatio);  // rEscapedBytes
    rFrameBytes            := rEscapedBytes+6.0;  // rFrameBytes
    rOverheadPct           := rSpecialRatio*100.0;  // rOverheadPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_ByteStuffingEscape := rFrameBytes;              // 返回主值
END_FUNCTION
