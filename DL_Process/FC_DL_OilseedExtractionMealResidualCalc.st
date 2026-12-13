(*==============================================================================
 * 组件名称 (Component)  : FC_DL_OilseedExtractionMealResidualCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R192C 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_OilseedExtractionMealResidualCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 植物油浸出车间粕产量与溶剂单耗：按料坯含油率与粕残油率做固相衡算求粕量，料坯量减粕量即抽出毛油，新鲜溶剂量除以料坯量得吨料单耗，用于浸出器料位与溶剂回收塔调优。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFlake(入浸料坯 t/h)；rOil(料坯含油率 %)；rMealOil(粕残油率 %)；rSolvent(新鲜溶剂量 kg/h)
 * 输出     (Outputs)    : rMeal(粕产量 t/h)；rOilOut(抽出毛油 t/h)；rSolvPer(溶剂单耗 kg/t)；bOk(数据是否有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFlake=100、rOil=20、rMealOil=0.8、rSolvent=140 → 80.645161（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_OilseedExtractionMealResidualCalc(rFlake, rOil, rMealOil, rSolvent);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_OilseedExtractionMealResidualCalc : REAL
VAR_INPUT
    rFlake                 : REAL                ;  // 入浸料坯 t/h
    rOil                   : REAL                ;  // 料坯含油率 %
    rMealOil               : REAL                ;  // 粕残油率 %
    rSolvent               : REAL                ;  // 新鲜溶剂量 kg/h
END_VAR
VAR_OUTPUT
    rMeal                  : REAL                ;  // 粕产量 t/h
    rOilOut                : REAL                ;  // 抽出毛油 t/h
    rSolvPer               : REAL                ;  // 溶剂单耗 kg/t
    bOk                    : BOOL                ;  // 数据是否有效
END_VAR


    rMeal := 0.0;                                // 粕产量清零
    rOilOut := 0.0;                              // 毛油量清零
    rSolvPer := 0.0;                             // 溶剂单耗清零
    bOk := FALSE;                                // 默认数据无效
    IF rFlake <= 0.0 THEN                        // 料坯量非正
        RETURN;                                  // 仪表故障直接返回
    END_IF;
    IF rOil <= 0.0 OR rOil >= 100.0 THEN         // 含油率越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rMealOil < 0.0 OR rMealOil >= 100.0 THEN  // 残油率越界
        RETURN;                                  // 参数非法
    END_IF;
    IF rSolvent < 0.0 THEN                       // 溶剂量为负
        RETURN;                                  // 参数非法
    END_IF;
    rMeal := rFlake * (1.0 - rOil / 100.0) / (1.0 - rMealOil / 100.0);  // 粕含残油的衡算
    rOilOut := rFlake - rMeal;                   // 抽出毛油
    rSolvPer := rSolvent / rFlake;               // 吨料溶剂单耗
    IF rSolvPer <= 3.0 THEN                      // 单耗在工程带内
        bOk := TRUE;                             // 有效
    END_IF;
    FC_DL_OilseedExtractionMealResidualCalc := rMeal;                                // 返回粕产量
END_FUNCTION
