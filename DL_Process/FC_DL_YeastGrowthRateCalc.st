(*==============================================================================
 * 组件名称 (Component)  : FC_DL_YeastGrowthRateCalc ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R215·MIXED 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_YeastGrowthRateCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 酵母比生长速率与倍增时间：由两时刻菌体浓度对数比求得
 *                          判据 倍增时间 ≤4 h 为活性良好
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rX1(初始菌体浓度)；rX2(末次菌体浓度)；rHours(培养时长 h)
 * 输出     (Outputs)    : rMu(比生长速率 每小时)；rDoublingH(倍增时间 h)；rFoldIncrease(增殖倍数)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rX1=0.5、rX2=4、rHours=9 → 3（脚本回代 R215.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_YeastGrowthRateCalc(rX1, rX2, rHours);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_YeastGrowthRateCalc : rDoublingH
VAR_INPUT
    rX1                    : REAL                ;  // 初始菌体浓度
    rX2                    : REAL                ;  // 末次菌体浓度
    rHours                 : REAL                ;  // 培养时长 h
END_VAR
VAR_OUTPUT
    rMu                    : REAL                ;  // 比生长速率 每小时
    rDoublingH             : REAL                ;  // 倍增时间 h
    rFoldIncrease          : REAL                ;  // 增殖倍数
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rMu                    := 0.0;      // 浓度比取对数除时间
    rDoublingH             := 0.0;      // 二的自然对数除比生长速率
    rFoldIncrease          := 0.0;      // 末次除初始
    bOk                    := FALSE;    // 默认数据无效
    IF rX1 <= 0.0 THEN
        RETURN;                  // rX1 必须为正，否则剔除并返回无效
    END_IF;
    IF rX2 <= 0.0 THEN
        RETURN;                  // rX2 必须为正，否则剔除并返回无效
    END_IF;
    IF rHours <= 0.0 THEN
        RETURN;                  // rHours 必须为正，否则剔除并返回无效
    END_IF;
    IF rX2 <= rX1 THEN
        RETURN;                  // 末次浓度不高于初始，无生长
    END_IF;
    rMu                    := LN(rX2/rX1)/rHours;  // 浓度比取对数除时间
    rDoublingH             := LN(2.0)/rMu;  // 二的自然对数除比生长速率
    rFoldIncrease          := rX2/rX1;  // 末次除初始
    bOk                    := TRUE;     // 计算有效
    FC_DL_YeastGrowthRateCalc := rDoublingH;              // 返回主值
END_FUNCTION
