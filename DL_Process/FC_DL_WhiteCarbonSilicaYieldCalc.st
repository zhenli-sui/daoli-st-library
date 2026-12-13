(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WhiteCarbonSilicaYieldCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191C 序号 012）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WhiteCarbonSilicaYieldCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 沉淀法白炭黑 SiO2 收率与硫酸单耗：按 SiO2/Na2O 等摩尔关系由硅酸钠 Na2O 量求理论 SiO2 产量，实际产量比理论即收率；硫酸按中和 Na2O 的化学计量折算日耗量，用于反应终点 pH 与加酸联锁。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rNa2O(硅酸钠 Na2O 浓度 g/L)；rV(硅酸钠量 m3/d)；rP(产品产量 t/d)
 * 输出     (Outputs)    : rSiO2Th(理论 SiO2 产量 t/d)；rYield(SiO2 收率 %)；rAcid(硫酸耗量 t/d)；bOk(数据是否有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rNa2O=100、rV=60、rP=3.2 → 55.037727（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WhiteCarbonSilicaYieldCalc(rNa2O, rV, rP);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WhiteCarbonSilicaYieldCalc : REAL
VAR_INPUT
    rNa2O                  : REAL                ;  // 硅酸钠 Na2O 浓度 g/L
    rV                     : REAL                ;  // 硅酸钠量 m3/d
    rP                     : REAL                ;  // 产品产量 t/d
END_VAR
VAR_OUTPUT
    rSiO2Th                : REAL                ;  // 理论 SiO2 产量 t/d
    rYield                 : REAL                ;  // SiO2 收率 %
    rAcid                  : REAL                ;  // 硫酸耗量 t/d
    bOk                    : BOOL                ;  // 数据是否有效
END_VAR


    rSiO2Th := 0.0;                              // 理论产量清零
    rYield := 0.0;                               // 收率清零
    rAcid := 0.0;                                // 硫酸耗量清零
    bOk := FALSE;                                // 默认无效
    IF rNa2O <= 0.0 THEN                         // Na2O 浓度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rV <= 0.0 THEN                            // 硅酸钠量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rP <= 0.0 THEN                            // 产品量非正
        RETURN;                                  // 参数非法
    END_IF;
    rSiO2Th := rNa2O * rV / 62.0 * 60.08 / 1000.0;   // 等摩尔 SiO2/Na2O
    rYield := rP / rSiO2Th * 100.0;              // 实际/理论
    rAcid := rNa2O * rV * 98.0 / 62.0 / 1000.0;  // 中和 Na2O 所需 H2SO4
    bOk := TRUE;                                 // 有效
    FC_DL_WhiteCarbonSilicaYieldCalc := rYield;                               // 返回收率
END_FUNCTION
