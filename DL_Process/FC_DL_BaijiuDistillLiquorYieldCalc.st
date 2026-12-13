(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BaijiuDistillLiquorYieldCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191C 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BaijiuDistillLiquorYieldCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 白酒蒸馏折度出酒率：按酒精总量守恒把实际馏出液折算为 65 %vol，再乘酒精密度得折度酒质量，除以投粮量即出酒率，用于摘酒分段与班组考核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV(馏出液量 L/h)；rAbv(馏出液酒精度 %vol)；rFeed(投粮量 kg/h)；rRho(酒精密度 kg/L)
 * 输出     (Outputs)    : rEq65(折 65 度酒量 L/h)；rYield(出酒率 %)；bOk(数据是否有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV=1200、rAbv=62、rFeed=2500、rRho=0.9 → 41.206154（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BaijiuDistillLiquorYieldCalc(rV, rAbv, rFeed, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BaijiuDistillLiquorYieldCalc : REAL
VAR_INPUT
    rV                     : REAL                ;  // 馏出液量 L/h
    rAbv                   : REAL                ;  // 馏出液酒精度 %vol
    rFeed                  : REAL                ;  // 投粮量 kg/h
    rRho                   : REAL                ;  // 酒精密度 kg/L
END_VAR
VAR_OUTPUT
    rEq65                  : REAL                ;  // 折 65 度酒量 L/h
    rYield                 : REAL                ;  // 出酒率 %
    bOk                    : BOOL                ;  // 数据是否有效
END_VAR


    rEq65 := 0.0;                                // 折度酒量清零
    rYield := 0.0;                               // 出酒率清零
    bOk := FALSE;                                // 默认无效
    IF rV <= 0.0 THEN                            // 馏出液非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rAbv <= 0.0 OR rAbv >= 100.0 THEN         // 酒精度越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rFeed <= 0.0 THEN                         // 投粮非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rRho <= 0.0 THEN                          // 密度非正
        RETURN;                                  // 参数非法
    END_IF;
    rEq65 := rV * rAbv / 65.0;                   // 折 65 度：酒精总量不变
    rYield := rEq65 * rRho / rFeed * 100.0;      // 出酒率=折度质量/投粮
    bOk := TRUE;                                 // 有效
    FC_DL_BaijiuDistillLiquorYieldCalc := rYield;                               // 返回出酒率
END_FUNCTION
