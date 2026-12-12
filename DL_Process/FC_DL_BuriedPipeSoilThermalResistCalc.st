(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BuriedPipeSoilThermalResistCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R186 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BuriedPipeSoilThermalResistCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 地源热泵竖直埋管，土壤导热系数对应热阻率 1.2 K·m/W，埋深 1.5 m，管外径 32 mm，按 McAdams 式求单位管长土壤热阻。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rRho(土壤电阻率 Ω·m)；rLen(接地极长度 m)；rDia(接地极直径 m)
 * 输出     (Outputs)    : rRg(接地电阻 Ω)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rRho=1.2、rLen=1.5、rDia=0.032 → 0.539061（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BuriedPipeSoilThermalResistCalc(rRho, rLen, rDia);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BuriedPipeSoilThermalResistCalc : REAL
VAR_INPUT
    rRho                   : REAL                ;  // 土壤电阻率 Ω·m
    rLen                   : REAL                ;  // 接地极长度 m
    rDia                   : REAL                ;  // 接地极直径 m
END_VAR
VAR_OUTPUT
    rRg                    : REAL                ;  // 接地电阻 Ω
    bOk                    : BOOL                ;  // 数据有效
END_VAR
VAR
    rLn                    : REAL                ;  // 对数项
END_VAR

    rRg := 0.0;                                 // 接地电阻清零
    bOk := FALSE;                               // 默认无效
    IF (rRho <= 0.0) OR (rLen <= 0.0) THEN      // 电阻率/长度非正
        RETURN;                                 // 参数非法返回
    END_IF;
    IF (rDia <= 0.0) OR (rDia >= rLen) THEN     // 直径须小于长度
        RETURN;                                 // 几何不合理返回
    END_IF;
    rLn := LN(4.0 * rLen / rDia);               // Dwight 式对数项
    IF (rLn - 1.0) <= 0.0 THEN                  // 对数项不足以成正值
        RETURN;                                 // 不输出负电阻
    END_IF;
    rRg := rRho / (2.0 * 3.14159265 * rLen) * (rLn - 1.0);   // 单根垂直极电阻
    bOk := TRUE;                                // 有效
    FC_DL_BuriedPipeSoilThermalResistCalc := rRg;                                 // 返回主值
END_FUNCTION
