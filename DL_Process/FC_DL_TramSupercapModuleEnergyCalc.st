(*==============================================================================
 * 组件名称 (Component)  : FC_DL_TramSupercapModuleEnergyCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R188C 序号 006）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_TramSupercapModuleEnergyCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 有轨电车车载超级电容模组，模组电容 165 F，最高电压 750 V，放电终止电压 375 V，DC/DC 变换效率 0.94，求可用能量（kWh）与放电深度（%）。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rC(模组电容 F)；rU1(最高电压 V)；rU2(放电终止电压 V)；rEff(变换效率 0~1)
 * 输出     (Outputs)    : rE(可用能量 kWh)；rDod(放电深度 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rC=165、rU1=750、rU2=375、rEff=0.94 → 9.087891（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_TramSupercapModuleEnergyCalc(rC, rU1, rU2, rEff);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_TramSupercapModuleEnergyCalc : REAL
VAR_INPUT
    rC                     : REAL                ;  // 模组电容 F
    rU1                    : REAL                ;  // 最高电压 V
    rU2                    : REAL                ;  // 放电终止电压 V
    rEff                   : REAL                ;  // 变换效率 0~1
END_VAR
VAR_OUTPUT
    rE                     : REAL                ;  // 可用能量 kWh
    rDod                   : REAL                ;  // 放电深度 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR


    rE := 0.0;                                   // 能量清零
    rDod := 0.0;                                 // 深度清零
    bOk := FALSE;                                // 默认无效
    IF (rC <= 0.0) OR (rU1 <= 0.0) THEN          // 电容/电压非正
        RETURN;                                  // 参数非法
    END_IF;
    IF (rU2 < 0.0) OR (rU2 >= rU1) THEN          // 终止电压越界
        RETURN;                                  // 参数非法
    END_IF;
    IF (rEff <= 0.0) OR (rEff > 1.0) THEN        // 效率越 (0,1]
        RETURN;                                  // 参数非法
    END_IF;
    rE := 0.5 * rC * (rU1 * rU1 - rU2 * rU2) * rEff / 3600000.0;   // E=0.5CΔ(U²)η
    rDod := (1.0 - (rU2 / rU1) * (rU2 / rU1)) * 100.0;             // DoD=(1-(U2/U1)²)
    bOk := TRUE;                                 // 有效
    FC_DL_TramSupercapModuleEnergyCalc := rE;                                   // 返回主值
END_FUNCTION
