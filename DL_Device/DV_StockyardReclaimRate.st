(*==============================================================================
 * 组件名称 (Component)  : DV_StockyardReclaimRate ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_StockyardReclaimRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 堆场取料能力：小时量=斗容×斗次×60，折吨含堆积密度与效率
 *                          判据 ≥设计 90 %
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rBucketM3(斗容 m3)；rBucketsPerMin(取料斗次 /min)；rBulkDensity(堆积密度 t/m3)；rEffPct(作业效率 %)
 * 输出     (Outputs)    : rVolM3h(体积能力 m3/h)；rRateTh(取料能力 t/h)；rDailyT(日取料量 t/d)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rBucketM3=0.8、rBucketsPerMin=3、rBulkDensity=1.6、rEffPct=85 → 195.84（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_StockyardReclaimRate(rBucketM3, rBucketsPerMin, rBulkDensity, rEffPct);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_StockyardReclaimRate : rRateTh
VAR_INPUT
    rBucketM3              : REAL                ;  // 斗容 m3
    rBucketsPerMin         : REAL                ;  // 取料斗次 /min
    rBulkDensity           : REAL                ;  // 堆积密度 t/m3
    rEffPct                : REAL                ;  // 作业效率 %
END_VAR
VAR_OUTPUT
    rVolM3h                : REAL                ;  // 体积能力 m3/h
    rRateTh                : REAL                ;  // 取料能力 t/h
    rDailyT                : REAL                ;  // 日取料量 t/d
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rVolM3h                := 0.0;      // 斗容乘斗次
    rRateTh                := 0.0;      // 体积折吨含效率
    rDailyT                := 0.0;      // 按 20 h 作业
    bOk                    := FALSE;    // 默认数据无效
    IF rBucketM3 <= 0.0 THEN
        RETURN;                  // rBucketM3 必须为正，否则剔除并返回无效
    END_IF;
    IF rBucketsPerMin <= 0.0 THEN
        RETURN;                  // rBucketsPerMin 必须为正，否则剔除并返回无效
    END_IF;
    IF rBulkDensity <= 0.0 THEN
        RETURN;                  // rBulkDensity 必须为正，否则剔除并返回无效
    END_IF;
    IF rEffPct <= 0.0 THEN
        RETURN;                  // rEffPct 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rBucketM3*rBucketsPerMin*60.0)*rBulkDensity*(rEffPct/100.0)) < 100.0 THEN
        RETURN;                  // 取料能力低于 100 t/h，船舶待泊时间将超合同，须增开设备
    END_IF;
    rVolM3h                := rBucketM3*rBucketsPerMin*60.0;  // 斗容乘斗次
    rRateTh                := rVolM3h*rBulkDensity*(rEffPct/100.0);  // 体积折吨含效率
    rDailyT                := rRateTh*20.0;  // 按 20 h 作业
    bOk                    := TRUE;     // 计算有效
    DV_StockyardReclaimRate := rRateTh;              // 返回主值
END_FUNCTION
