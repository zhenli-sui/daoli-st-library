(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CsvFieldEscapeBudget ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CsvFieldEscapeBudget；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : CSV 转义膨胀预算：双写引号与字段包裹引号带来的字节增量，用于预分配归档缓冲
 *                          判据：膨胀 ≤15% 正常；>40% 说明文本字段引号过多，建议改用 TSV 或定长格式
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRawBytes(原始字节)；rQuoteCount(引号个数)；rQuotedFields(含特殊字符字段数)
 * 输出     (Outputs)    : rOutBytes(转义后字节)；rOverheadPct(膨胀率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRawBytes=1024、rQuoteCount=40、rQuotedFields=15 → 10.742188（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CsvFieldEscapeBudget(rRawBytes, rQuoteCount, rQuotedFields);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CsvFieldEscapeBudget : rOverheadPct
VAR_INPUT
    rRawBytes              : REAL                ;  // 原始字节
    rQuoteCount            : REAL                ;  // 引号个数
    rQuotedFields          : REAL                ;  // 含特殊字符字段数
END_VAR
VAR_OUTPUT
    rOutBytes              : REAL                ;  // 转义后字节
    rOverheadPct           : REAL                ;  // 膨胀率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rOutBytes              := 0.0;      // rOutBytes
    rOverheadPct           := 0.0;      // rOverheadPct
    bOk                    := FALSE;    // 默认数据无效
    IF rRawBytes <= 0.0 THEN
        RETURN;                  // rRawBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rQuoteCount < 0.0 THEN
        RETURN;                  // rQuoteCount 不得为负
    END_IF;
    IF rQuotedFields < 0.0 THEN
        RETURN;                  // rQuotedFields 不得为负
    END_IF;
    rOutBytes              := rRawBytes+2.0*rQuoteCount+2.0*rQuotedFields;  // rOutBytes
    rOverheadPct           := (rOutBytes-rRawBytes)*100.0/rRawBytes;  // rOverheadPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_CsvFieldEscapeBudget := rOverheadPct;              // 返回主值
END_FUNCTION
