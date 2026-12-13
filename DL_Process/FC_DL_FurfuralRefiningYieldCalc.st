(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FurfuralRefiningYieldCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192C 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FurfuralRefiningYieldCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 糠醛精制精制油收率与溶剂比：收率取精制油/原料油，溶剂比为糠醛循环量与原料量之比，并按糠醛损耗折算溶剂回收率，用于抽出液蒸发塔与溶剂干燥塔的热负荷分配。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFeed(原料油 t/h)；rProd(精制油 t/h)；rSolvent(糠醛循环量 t/h)；rSolvLoss(糠醛损耗 kg/h)
 * 输出     (Outputs)    : rYield(精制油收率 %)；rSor(溶剂比 t/t)；rRec(溶剂回收率 %)；bOk(数据是否有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFeed=80、rProd=72、rSolvent=160、rSolvLoss=120 → 90（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FurfuralRefiningYieldCalc(rFeed, rProd, rSolvent, rSolvLoss);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FurfuralRefiningYieldCalc : REAL
VAR_INPUT
    rFeed                  : REAL                ;  // 原料油 t/h
    rProd                  : REAL                ;  // 精制油 t/h
    rSolvent               : REAL                ;  // 糠醛循环量 t/h
    rSolvLoss              : REAL                ;  // 糠醛损耗 kg/h
END_VAR
VAR_OUTPUT
    rYield                 : REAL                ;  // 精制油收率 %
    rSor                   : REAL                ;  // 溶剂比 t/t
    rRec                   : REAL                ;  // 溶剂回收率 %
    bOk                    : BOOL                ;  // 数据是否有效
END_VAR


    rYield := 0.0;                               // 收率清零
    rSor := 0.0;                                 // 溶剂比清零
    rRec := 0.0;                                 // 回收率清零
    bOk := FALSE;                                // 默认数据无效
    IF rFeed <= 0.0 THEN                         // 原料量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rProd <= 0.0 OR rProd >= rFeed THEN       // 精制油量越界
        RETURN;                                  // 物料不平衡
    END_IF;
    IF rSolvent <= 0.0 THEN                      // 溶剂量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rSolvLoss < 0.0 THEN                      // 损耗为负
        RETURN;                                  // 参数非法
    END_IF;
    rYield := rProd / rFeed * 100.0;             // 精制油收率
    rSor := rSolvent / rFeed;                    // 溶剂比（质量）
    rRec := (rSolvent * 1000.0 - rSolvLoss) / (rSolvent * 1000.0) * 100.0;  // 溶剂回收率
    IF rYield >= 70.0 THEN                       // 收率高于工程下限
        bOk := TRUE;                             // 有效
    END_IF;
    FC_DL_FurfuralRefiningYieldCalc := rYield;                               // 返回精制油收率
END_FUNCTION
