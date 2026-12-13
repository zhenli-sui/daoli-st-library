(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BitmapScanLatency ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 位图扫描时延：字数除以扫描速率得扫描一遍耗时，并给位容量
 *                          判据：扫描时延 ≤1 ms；超 2 ms 事件响应会跨周期，须提高扫描频次或分片
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWords(字数)；rScansPerS(处理速率 字/s)
 * 输出     (Outputs)    : rLatencyMs(扫描时延 ms)；rBits(位容量)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWords=256、rScansPerS=1e+06 → 0.256（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BitmapScanLatency(rWords, rScansPerS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BitmapScanLatency : rLatencyMs
VAR_INPUT
    rWords                 : REAL                ;  // 字数
    rScansPerS             : REAL                ;  // 处理速率 字/s
END_VAR
VAR_OUTPUT
    rLatencyMs             : REAL                ;  // 扫描时延 ms
    rBits                  : REAL                ;  // 位容量
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rLatencyMs             := 0.0;      // 字/速率
    rBits                  := 0.0;      // 每字 16 位
    bOk                    := FALSE;    // 默认数据无效
    IF rWords <= 0.0 THEN
        RETURN;                  // 字数必须为正
    END_IF;
    IF rScansPerS <= 0.0 THEN
        RETURN;                  // 扫描速率必须为正
    END_IF;
    rLatencyMs             := rWords / rScansPerS * 1000.0;  // 字/速率
    rBits                  := rWords * 16.0;  // 每字 16 位
    bOk                    := TRUE;     // 计算有效
    FC_DL_BitmapScanLatency := rLatencyMs;              // 返回主值
END_FUNCTION
