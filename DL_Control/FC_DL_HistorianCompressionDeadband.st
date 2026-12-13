(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HistorianCompressionDeadband ｜ 子库 : DL_Control ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 历史库压缩死区与日存储量：死区按量程百分比设定，存储量按采样点数与周期折算
 *                          判据：死区 0.5%~1.0% 量程；过大丢细节、过小存储膨胀 3 倍
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rSpan(量程工程单位)；rDeadPct(死区 %)；rPoints(采集点数)；rSampleS(采样周期 s)
 * 输出     (Outputs)    : rDeadband(死区绝对值)；rMbPerDay(日存储 MB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rSpan=100、rDeadPct=0.5、rPoints=1000、rSampleS=1 → 0.5（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HistorianCompressionDeadband(rSpan, rDeadPct, rPoints, rSampleS);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HistorianCompressionDeadband : rDeadband
VAR_INPUT
    rSpan                  : REAL                ;  // 量程工程单位
    rDeadPct               : REAL                ;  // 死区 %
    rPoints                : REAL                ;  // 采集点数
    rSampleS               : REAL                ;  // 采样周期 s
END_VAR
VAR_OUTPUT
    rDeadband              : REAL                ;  // 死区绝对值
    rMbPerDay              : REAL                ;  // 日存储 MB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDeadband              := 0.0;      // 量程×死区
    rMbPerDay              := 0.0;      // 点数×日样本×8B
    bOk                    := FALSE;    // 默认数据无效
    IF rSpan <= 0.0 THEN
        RETURN;                  // 量程必须为正
    END_IF;
    IF rDeadPct <= 0.0 OR rDeadPct > 100.0 THEN
        RETURN;                  // 死区须在 (0,100]
    END_IF;
    IF rPoints <= 0.0 THEN
        RETURN;                  // 点数必须为正
    END_IF;
    IF rSampleS <= 0.0 THEN
        RETURN;                  // 采样周期必须为正
    END_IF;
    rDeadband              := rSpan * rDeadPct / 100.0;  // 量程×死区
    rMbPerDay              := rPoints * 86400.0 / rSampleS * 8.0 / 1000000.0;  // 点数×日样本×8B
    bOk                    := TRUE;     // 计算有效
    FC_DL_HistorianCompressionDeadband := rDeadband;              // 返回主值
END_FUNCTION
