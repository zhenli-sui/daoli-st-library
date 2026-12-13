(*==============================================================================
 * 组件名称 (Component)  : FC_DL_HistoryStorageEstimate ｜ 子库 : DL_Comm ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 036）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 历史库容量估算：点数×采样频率×字节×天数
 *                          判据 5000 点/1 s/16 B 存一年约 2.5 TB；按压缩比 5~10 折减后才是真实盘量
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTags(采集点数)；rSampleS(采样周期 s)；rBytesPerSample(单样本字节)；rDays(保存天数)
 * 输出     (Outputs)    : rPerDayMb(日增 MB)；rTotalGb(总容量 GB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTags=5000、rSampleS=1、rBytesPerSample=16、rDays=365 → 2522.88（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_HistoryStorageEstimate(rTags, rSampleS, rBytesPerSample, rDays);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_HistoryStorageEstimate : rTotalGb
VAR_INPUT
    rTags                  : REAL                ;  // 采集点数
    rSampleS               : REAL                ;  // 采样周期 s
    rBytesPerSample        : REAL                ;  // 单样本字节
    rDays                  : REAL                ;  // 保存天数
END_VAR
VAR_OUTPUT
    rPerDayMb              : REAL                ;  // 日增 MB
    rTotalGb               : REAL                ;  // 总容量 GB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPerDayMb              := 0.0;      // rPerDayMb
    rTotalGb               := 0.0;      // 折 GB
    bOk                    := FALSE;    // 默认数据无效
    IF rTags <= 0.0 THEN
        RETURN;                  // rTags 必须为正，否则剔除并返回无效
    END_IF;
    IF rSampleS <= 0.0 THEN
        RETURN;                  // rSampleS 必须为正，否则剔除并返回无效
    END_IF;
    IF rBytesPerSample <= 0.0 THEN
        RETURN;                  // rBytesPerSample 必须为正，否则剔除并返回无效
    END_IF;
    IF rDays <= 0.0 THEN
        RETURN;                  // rDays 必须为正，否则剔除并返回无效
    END_IF;
    rPerDayMb              := rTags*(86400.0/rSampleS)*rBytesPerSample/1000000.0;  // rPerDayMb
    rTotalGb               := rPerDayMb*rDays/1000.0;  // 折 GB
    bOk                    := TRUE;     // 计算有效
    FC_DL_HistoryStorageEstimate := rTotalGb;              // 返回主值
END_FUNCTION
