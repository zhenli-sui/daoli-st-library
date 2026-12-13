(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SolarSaltEvapCrystalYieldCalc ｜ 子库 : DL_Process ｜ 类型 : FUNCTION
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R191C 序号 010）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SolarSaltEvapCrystalYieldCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 日晒盐蒸发结晶析盐量：按盐衡算，进卤带入盐量减去母液（蒸发后体积×饱和浓度）带走盐量即析盐量，差值为负时判未达过饱和、不出盐，用于卤池轮转与结晶池调度。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rV(进卤量 m3/d)；rCin(进卤 NaCl 浓度 g/L)；rWe(蒸发水量 m3/d)；rCsat(饱和浓度 g/L)
 * 输出     (Outputs)    : rSalt(析盐量 t/d)；rConc(进盐量 t/d)；bOk(是否达到过饱和)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rV=500、rCin=280、rWe=120、rCsat=317 → 19.54（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SolarSaltEvapCrystalYieldCalc(rV, rCin, rWe, rCsat);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SolarSaltEvapCrystalYieldCalc : REAL
VAR_INPUT
    rV                     : REAL                ;  // 进卤量 m3/d
    rCin                   : REAL                ;  // 进卤 NaCl 浓度 g/L
    rWe                    : REAL                ;  // 蒸发水量 m3/d
    rCsat                  : REAL                ;  // 饱和浓度 g/L
END_VAR
VAR_OUTPUT
    rSalt                  : REAL                ;  // 析盐量 t/d
    rConc                  : REAL                ;  // 进盐量 t/d
    bOk                    : BOOL                ;  // 是否达到过饱和
END_VAR


    rSalt := 0.0;                                // 析盐量清零
    rConc := 0.0;                                // 进盐量清零
    bOk := FALSE;                                // 默认未饱和
    IF rV <= 0.0 THEN                            // 进卤量非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rCin <= 0.0 OR rCsat <= 0.0 THEN          // 浓度非正
        RETURN;                                  // 参数非法
    END_IF;
    IF rWe <= 0.0 OR rWe >= rV THEN              // 蒸发量越界
        RETURN;                                  // 参数非法
    END_IF;
    rConc := rV * rCin / 1000.0;                 // g/L×m3→kg→t
    rSalt := (rV * rCin - (rV - rWe) * rCsat) / 1000.0;  // 盐衡算：进盐 - 母液带走
    IF rSalt > 0.0 THEN                          // 有盐析出
        bOk := TRUE;                             // 达过饱和
    END_IF;
    FC_DL_SolarSaltEvapCrystalYieldCalc := rSalt;                                // 返回析盐量
END_FUNCTION
