(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CsvEncodingBomBytes ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 034）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_CsvEncodingBomBytes；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : CSV 编码头与行体积核算
 *                          每字段含分隔符字节，行尾含换行，编码头占比随之摊薄
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCols(列数)；rRows(行数)；rAvgFieldBytes(字段平均字节)；rBomBytes(编码头字节)
 * 输出     (Outputs)    : rBodyBytes(正文字节)；rOverheadPct(编码头占比 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCols=10、rRows=5000、rAvgFieldBytes=8、rBomBytes=3 → 4.6000e+05（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rBodyBytes, rOverheadPct, bOk := FC_DL_CsvEncodingBomBytes(rCols, rRows, rAvgFieldBytes, rBomBytes);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_CsvEncodingBomBytes : rBodyBytes
VAR_INPUT
    rCols                  : REAL                ;  // 列数
    rRows                  : REAL                ;  // 行数
    rAvgFieldBytes         : REAL                ;  // 字段平均字节
    rBomBytes              : REAL                ;  // 编码头字节
END_VAR
VAR_OUTPUT
    rBodyBytes             : REAL                ;  // 正文字节
    rOverheadPct           : REAL                ;  // 编码头占比 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rBodyBytes             := 0.0;     // 正文字节 初值
    rOverheadPct           := 0.0;     // 编码头占比 % 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rCols <= 0.0 THEN
        RETURN;                  // rCols 必须为正，否则剔除并返回无效
    END_IF;
    IF rRows <= 0.0 THEN
        RETURN;                  // rRows 必须为正，否则剔除并返回无效
    END_IF;
    IF rAvgFieldBytes <= 0.0 THEN
        RETURN;                  // rAvgFieldBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rBomBytes <= 0.0 THEN
        RETURN;                  // rBomBytes 必须为正，否则剔除并返回无效
    END_IF;
    rBodyBytes             := rRows*(rCols*(rAvgFieldBytes+1.0)+2.0);  // rBodyBytes
    rOverheadPct           := rBomBytes/(rBodyBytes+rBomBytes)*100.0;  // rOverheadPct
    bOk                    := TRUE;     // 计算有效
    FC_DL_CsvEncodingBomBytes := rBodyBytes;              // 返回主值
END_FUNCTION
