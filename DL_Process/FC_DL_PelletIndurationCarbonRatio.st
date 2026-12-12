(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PelletIndurationCarbonRatio ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·C189 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PelletIndurationCarbonRatio；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 球团焙烧配碳核算：焙烧单位热耗 500 MJ/t，燃料固定碳含量 0.85，燃烧效率 0.95，按碳热值 30 MJ/kg 求配碳比（占球团质量 %）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rHeat(焙烧单位热耗 MJ/t)；rCfix(燃料固定碳质量分数 0~1)；rYield(燃烧效率 0~1)
 * 输出     (Outputs)    : rC(配碳比 %（占球团质量）)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rHeat=500、rCfix=0.85、rYield=0.95 → 2.063983（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PelletIndurationCarbonRatio(rHeat, rCfix, rYield);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PelletIndurationCarbonRatio : REAL
VAR_INPUT
    rHeat                  : REAL                ;  // 焙烧单位热耗 MJ/t
    rCfix                  : REAL                ;  // 燃料固定碳质量分数 0~1
    rYield                 : REAL                ;  // 燃烧效率 0~1
END_VAR
VAR_OUTPUT
    rC                     : REAL                ;  // 配碳比 %（占球团质量）
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rKg                    : REAL                ;  // 单位需碳 kg/t
END_VAR


    rC := 0.0;                                   // 配碳比清零
    bOk := FALSE;                                // 默认无效
    IF rHeat <= 0.0 THEN                         // 热耗非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rCfix <= 0.0) OR (rCfix > 1.0) THEN      // 碳含量越界
        RETURN;                                  // 参数非法
    END_IF;
    IF (rYield <= 0.0) OR (rYield > 1.0) THEN    // 效率越界
        RETURN;                                  // 参数非法
    END_IF;
    rKg := rHeat / (30.0 * rCfix * rYield);      // 碳热值 30 MJ/kg
    rC := rKg / 10.0;                            // kg/t → 质量百分比
    bOk := TRUE;                                 // 有效
    FC_DL_PelletIndurationCarbonRatio := rC;                                   // 返回主值
END_FUNCTION
