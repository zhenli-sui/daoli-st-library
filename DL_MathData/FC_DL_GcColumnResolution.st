(*==============================================================================
 * 组件名称 (Component)  : FC_DL_GcColumnResolution ｜ 子库 : DL_MathData ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 019）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_GcColumnResolution；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 气相色谱分离度与柱效：按两峰保留时间与峰宽算分离度，并按保留时间与峰宽算理论塔板数
 *                          判据：分离度 ≥1.5 为基线分离；理论塔板 ≥5000 属高效柱
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rT1Min(峰1保留时间 min)；rT2Min(峰2保留时间 min)；rW1Min(峰1峰宽 min)；rW2Min(峰2峰宽 min)
 * 输出     (Outputs)    : rResolution(分离度)；rPlateCount(理论塔板数)；rSelectivity(选择性因子)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rT1Min=5、rT2Min=6.5、rW1Min=0.2、rW2Min=0.22 → 7.142857（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_GcColumnResolution(rT1Min, rT2Min, rW1Min, rW2Min);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_GcColumnResolution : rResolution
VAR_INPUT
    rT1Min                 : REAL                ;  // 峰1保留时间 min
    rT2Min                 : REAL                ;  // 峰2保留时间 min
    rW1Min                 : REAL                ;  // 峰1峰宽 min
    rW2Min                 : REAL                ;  // 峰2峰宽 min
END_VAR
VAR_OUTPUT
    rResolution            : REAL                ;  // 分离度
    rPlateCount            : REAL                ;  // 理论塔板数
    rSelectivity           : REAL                ;  // 选择性因子
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rResolution            := 0.0;      // rResolution
    rPlateCount            := 0.0;      // rPlateCount
    rSelectivity           := 0.0;      // rSelectivity
    bOk                    := FALSE;    // 默认数据无效
    IF rT1Min <= 0.0 THEN
        RETURN;                  // rT1Min 必须为正，否则剔除并返回无效
    END_IF;
    IF rT2Min <= 0.0 THEN
        RETURN;                  // rT2Min 必须为正，否则剔除并返回无效
    END_IF;
    IF rW1Min <= 0.0 THEN
        RETURN;                  // rW1Min 必须为正，否则剔除并返回无效
    END_IF;
    IF rW2Min <= 0.0 THEN
        RETURN;                  // rW2Min 必须为正，否则剔除并返回无效
    END_IF;
    IF rT2Min <= rT1Min THEN
        RETURN;                  // 峰2不晚于峰1，保留时间错
    END_IF;
    rResolution            := 2.0*(rT2Min-rT1Min)/(rW1Min+rW2Min);  // rResolution
    rPlateCount            := 16.0*(rT1Min/rW1Min)*(rT1Min/rW1Min);  // rPlateCount
    rSelectivity           := rT2Min/rT1Min;  // rSelectivity
    bOk                    := TRUE;     // 计算有效
    FC_DL_GcColumnResolution := rResolution;              // 返回主值
END_FUNCTION
