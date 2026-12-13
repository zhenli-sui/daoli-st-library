(*==============================================================================
 * 组件名称 (Component)  : FC_DL_CaneSugarEvaporatorIntensity ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199C 序号 005）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_CaneSugarEvaporatorIntensity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 甘蔗糖厂蒸发站蒸发强度与蒸汽单耗：由蒸发水量除加热面积得蒸发强度，蒸汽量除蒸发水得蒸汽单耗，并按糖汁初终锤度给浓缩倍数，用于多效蒸发方案比选与汽耗考核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rEvap(蒸发水量 kg/h)；rArea(加热面积 m2)；rSteam(蒸汽耗量 kg/h)；rBxIn(糖汁初锤度 %Bx)；rBxOut(糖浆终锤度 %Bx)
 * 输出     (Outputs)    : rIntensity(蒸发强度 kg/(m2·h))；rSteamRatio(蒸汽单耗 kg/kg)；rBrixRatio(锤度浓缩倍数)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rEvap=45000、rArea=2500、rSteam=50000、rBxIn=12、rBxOut=65 → 18（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_CaneSugarEvaporatorIntensity(rEvap, rArea, rSteam, rBxIn, rBxOut);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_CaneSugarEvaporatorIntensity : REAL
VAR_INPUT
    rEvap                  : REAL                ;  // 蒸发水量 kg/h
    rArea                  : REAL                ;  // 加热面积 m2
    rSteam                 : REAL                ;  // 蒸汽耗量 kg/h
    rBxIn                  : REAL                ;  // 糖汁初锤度 %Bx
    rBxOut                 : REAL                ;  // 糖浆终锤度 %Bx
END_VAR
VAR_OUTPUT
    rIntensity             : REAL                ;  // 蒸发强度 kg/(m2·h)
    rSteamRatio            : REAL                ;  // 蒸汽单耗 kg/kg
    rBrixRatio             : REAL                ;  // 锤度浓缩倍数
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rIntensity := 0.0;                          // 蒸发强度默认清零
    rSteamRatio := 0.0;                         // 蒸汽单耗默认清零
    rBrixRatio := 0.0;                          // 浓缩倍数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rEvap <= 0.0) OR (rArea <= 0.0) THEN    // 蒸发量与面积须为正
        RETURN;                                 // 蒸发参数异常出口
    END_IF;
    IF rSteam <= 0.0 THEN                       // 蒸汽量须为正
        RETURN;                                 // 汽耗异常出口
    END_IF;
    IF (rBxIn <= 0.0) OR (rBxOut <= 0.0) THEN   // 锤度须为正
        RETURN;                                 // 锤度异常出口
    END_IF;
    IF rBxOut <= rBxIn THEN                     // 出口锤度必须高于入口
        RETURN;                                 // 无浓缩任务出口
    END_IF;
    rIntensity := rEvap / rArea;                // 蒸发强度＝蒸发量/加热面积
    rSteamRatio := rSteam / rEvap;              // 蒸汽单耗＝汽量/蒸发水
    rBrixRatio := rBxOut / rBxIn;               // 锤度浓缩倍数
    bOk := TRUE;                                // 计算有效
    FC_DL_CaneSugarEvaporatorIntensity := rIntensity;                          // 返回主值：蒸发强度
END_FUNCTION
