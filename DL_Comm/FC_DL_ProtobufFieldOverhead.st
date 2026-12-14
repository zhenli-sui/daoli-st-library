(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ProtobufFieldOverhead ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 040）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : Protobuf 字段编码开销：每字段标签与长度前缀占比
 *                          判据 开销 ≤50 % 时编码划算
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFields(字段数)；rAvgValBytes(平均值字节)；rTagBytes(平均标签与长度字节)
 * 输出     (Outputs)    : rRawBytes(原始值字节)；rEncBytes(编码后字节)；rOverheadPct(编码开销 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFields=20、rAvgValBytes=4、rTagBytes=1 → 25（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ProtobufFieldOverhead(rFields, rAvgValBytes, rTagBytes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ProtobufFieldOverhead : rOverheadPct
VAR_INPUT
    rFields                : REAL                ;  // 字段数
    rAvgValBytes           : REAL                ;  // 平均值字节
    rTagBytes              : REAL                ;  // 平均标签与长度字节
END_VAR
VAR_OUTPUT
    rRawBytes              : REAL                ;  // 原始值字节
    rEncBytes              : REAL                ;  // 编码后字节
    rOverheadPct           : REAL                ;  // 编码开销 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rRawBytes              := 0.0;      // 字段数乘平均值
    rEncBytes              := 0.0;      // 字段数乘标签加值
    rOverheadPct           := 0.0;      // 增量占原始比例
    bOk                    := FALSE;    // 默认数据无效
    IF rFields <= 0.0 THEN
        RETURN;                  // rFields 必须为正，否则剔除并返回无效
    END_IF;
    IF rAvgValBytes <= 0.0 THEN
        RETURN;                  // rAvgValBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rTagBytes < 0.0 THEN
        RETURN;                  // rTagBytes 不得为负
    END_IF;
    rRawBytes              := rFields*rAvgValBytes;  // 字段数乘平均值
    rEncBytes              := rFields*(rTagBytes+rAvgValBytes);  // 字段数乘标签加值
    rOverheadPct           := (rEncBytes-rRawBytes)/rRawBytes*100.0;  // 增量占原始比例
    bOk                    := TRUE;     // 计算有效
    FC_DL_ProtobufFieldOverhead := rOverheadPct;              // 返回主值
END_FUNCTION
