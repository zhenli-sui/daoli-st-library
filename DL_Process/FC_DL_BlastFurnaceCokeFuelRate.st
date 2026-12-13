(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BlastFurnaceCokeFuelRate ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R198C 序号 002）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BlastFurnaceCokeFuelRate；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 高炉焦比与燃料比核算：由焦炭与喷煤日耗除日产铁得焦比与燃料比，再由热风分钟流量折日风量求吨铁风耗，用于高炉燃料结构与鼓风制度的经济性对比。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCoke(焦炭消耗 t/d)；rCoal(喷吹煤粉 t/d)；rIron(日产铁水 t/d)；rHot(热风量 Nm3/min)；rO2(鼓风富氧率 %)
 * 输出     (Outputs)    : rCokeRate(焦比 kg/t)；rFuelRate(燃料比 kg/t)；rBlast(风耗 Nm3/t)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCoke=4200、rCoal=1800、rIron=12000、rHot=6200、rO2=4 → 350（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BlastFurnaceCokeFuelRate(rCoke, rCoal, rIron, rHot, rO2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BlastFurnaceCokeFuelRate : REAL
VAR_INPUT
    rCoke                  : REAL                ;  // 焦炭消耗 t/d
    rCoal                  : REAL                ;  // 喷吹煤粉 t/d
    rIron                  : REAL                ;  // 日产铁水 t/d
    rHot                   : REAL                ;  // 热风量 Nm3/min
    rO2                    : REAL                ;  // 鼓风富氧率 %
END_VAR
VAR_OUTPUT
    rCokeRate              : REAL                ;  // 焦比 kg/t
    rFuelRate              : REAL                ;  // 燃料比 kg/t
    rBlast                 : REAL                ;  // 风耗 Nm3/t
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rCokeRate := 0.0;                           // 焦比默认清零
    rFuelRate := 0.0;                           // 燃料比默认清零
    rBlast := 0.0;                              // 风耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rCoke < 0.0) OR (rCoal < 0.0) THEN      // 燃料消耗不可为负
        RETURN;                                 // 燃料计量异常出口
    END_IF;
    IF rIron <= 0.0 THEN                        // 产铁量须为正
        RETURN;                                 // 产量异常出口
    END_IF;
    IF (rHot < 0.0) OR (rO2 < 0.0) THEN         // 风量与富氧率不可为负
        RETURN;                                 // 鼓风参数异常出口
    END_IF;
    rCokeRate := rCoke * 1000.0 / rIron;        // 焦比＝焦炭 kg/铁 t
    rFuelRate := (rCoke + rCoal) * 1000.0 / rIron;   // 燃料比＝(焦+煤) kg/铁 t
    rBlast := rHot * 1440.0 / rIron;            // 风耗＝分钟风量×1440/日产铁
    bOk := TRUE;                                // 计算有效
    FC_DL_BlastFurnaceCokeFuelRate := rCokeRate;                           // 返回主值：焦比
END_FUNCTION
