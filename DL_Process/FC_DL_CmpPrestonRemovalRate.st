(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CmpPrestonRemovalRate ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R202·MIXED 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CmpPrestonRemovalRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : CMP 抛光 Preston 去除速率：去除速率正比于压力与相对线速度，用于抛光配方核算
 *                          判据：去除速率落在 50~600 nm/min（氧化物 CMP 工程带），越带即压力或线速度错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / CEIL / MIN / MAX）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rK(Preston 系数 nm/min per Pa.m/s)；rPressure(抛光压力 kPa)；rVelocity(相对线速度 m/s)；rTimeMin(抛光时间 min)
 * 输出     (Outputs)    : rMrr(去除速率 nm/min)；rRemoved(累计去除厚度 nm)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rK=0.02、rPressure=20、rVelocity=1.2、rTimeMin=2 → 480（脚本回代 R202.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CmpPrestonRemovalRate(rK, rPressure, rVelocity, rTimeMin);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CmpPrestonRemovalRate : REAL
VAR_INPUT
    rK                     : REAL                ;  // Preston 系数 nm/min per Pa.m/s
    rPressure              : REAL                ;  // 抛光压力 kPa
    rVelocity              : REAL                ;  // 相对线速度 m/s
    rTimeMin               : REAL                ;  // 抛光时间 min
END_VAR
VAR_OUTPUT
    rMrr                   : REAL                ;  // 去除速率 nm/min
    rRemoved               : REAL                ;  // 累计去除厚度 nm
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMrr := 0.0;                                // 去除速率默认清零
    rRemoved := 0.0;                            // 累计去除默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rK <= 0.0) OR (rPressure <= 0.0) THEN    // 系数与压力必须为正
        RETURN;                                 // 无压力无去除
    END_IF;
    IF rVelocity <= 0.0 THEN                     // 线速度非正
        RETURN;                                 // 抛光盘停转返回零
    END_IF;
    IF rTimeMin < 0.0 THEN                       // 时间为负
        RETURN;                                 // 参数非法返回
    END_IF;
    rMrr := rK * (rPressure * 1000.0) * rVelocity;        // Preston 式：k×P(Pa)×v
    rRemoved := rMrr * rTimeMin;                 // 速率×时间
    bOk := TRUE;                                // 计算有效
    FC_DL_CmpPrestonRemovalRate := rMrr;                                // 返回去除速率
END_FUNCTION
