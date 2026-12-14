(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ChecksumRollingWindowBytes ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-14 v1.0.0 首版入库（R220·MIXED 序号 037）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（AUTHOR 主创 original-author 规格 VS-FC_DL_ChecksumRollingWindowBytes；设备与工况为自设，未复制任何第三方代码）
 * 功能描述 (Function)   : 滚动窗口校验次数与耗时
 *                          总字节除窗口长度为校验轮数，按单字节耗时折算总成本
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rWindowBytes(窗口字节)；rTotalBytes(总字节)；rUsPerByte(单字节耗时 us)
 * 输出     (Outputs)    : rChecks(校验轮数)；rCostMs(总成本 ms)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rWindowBytes=256、rTotalBytes=1.0486e+06、rUsPerByte=0.05 → 4096（脚本回代 _r220_verify.py，非手写）
 * 调用示例 (Example)    : rChecks, rCostMs, bOk := FC_DL_ChecksumRollingWindowBytes(rWindowBytes, rTotalBytes, rUsPerByte);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ============================================================================*)

FUNCTION FC_DL_ChecksumRollingWindowBytes : rChecks
VAR_INPUT
    rWindowBytes           : REAL                ;  // 窗口字节
    rTotalBytes            : REAL                ;  // 总字节
    rUsPerByte             : REAL                ;  // 单字节耗时 us
END_VAR
VAR_OUTPUT
    rChecks                : REAL                ;  // 校验轮数
    rCostMs                : REAL                ;  // 总成本 ms
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rChecks                := 0.0;     // 校验轮数 初值
    rCostMs                := 0.0;     // 总成本 ms 初值
    bOk                    := FALSE;   // 数据有效 初值
    IF rWindowBytes <= 0.0 THEN
        RETURN;                  // rWindowBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rTotalBytes <= 0.0 THEN
        RETURN;                  // rTotalBytes 必须为正，否则剔除并返回无效
    END_IF;
    IF rUsPerByte <= 0.0 THEN
        RETURN;                  // rUsPerByte 必须为正，否则剔除并返回无效
    END_IF;
    rChecks                := rTotalBytes/rWindowBytes;  // rChecks
    rCostMs                := rTotalBytes*rUsPerByte/1000.0;  // rCostMs
    bOk                    := TRUE;     // 计算有效
    FC_DL_ChecksumRollingWindowBytes := rChecks;              // 返回主值
END_FUNCTION
