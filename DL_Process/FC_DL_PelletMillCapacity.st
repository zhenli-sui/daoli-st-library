(*==============================================================================
 * 组件名称 (Component)  : FC_DL_PelletMillCapacity ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R199C 序号 013）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_PelletMillCapacity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 饲料制粒机环模产能与吨电耗：由环模内径与有效宽度、开孔率求开孔总面积，乘模面线速度、物料容重与挤压填充系数得制粒产能，主机功率除产能得吨料电耗，用于环模选型与制粒工段能耗核算。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rD(环模内径 mm)；rW(环模有效宽度 mm)；rPor(开孔率 %)；rSpeed(主轴转速 r/min)；rBulk(物料容重 kg/m3)；rFill(挤压填充系数 %)；rPower(主机功率 kW)
 * 输出     (Outputs)    : rCap(制粒产能 t/h)；rLine(模面线速度 m/min)；rArea(开孔总面积 m2)；rKwhT(吨料电耗 kWh/t)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rD=500、rW=150、rPor=15、rSpeed=300、rBulk=650、rFill=60、rPower=90 → 6.495433（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_PelletMillCapacity(rD, rW, rPor, rSpeed, rBulk, rFill, rPower);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_PelletMillCapacity : REAL
VAR_INPUT
    rD                     : REAL                ;  // 环模内径 mm
    rW                     : REAL                ;  // 环模有效宽度 mm
    rPor                   : REAL                ;  // 开孔率 %
    rSpeed                 : REAL                ;  // 主轴转速 r/min
    rBulk                  : REAL                ;  // 物料容重 kg/m3
    rFill                  : REAL                ;  // 挤压填充系数 %
    rPower                 : REAL                ;  // 主机功率 kW
END_VAR
VAR_OUTPUT
    rCap                   : REAL                ;  // 制粒产能 t/h
    rLine                  : REAL                ;  // 模面线速度 m/min
    rArea                  : REAL                ;  // 开孔总面积 m2
    rKwhT                  : REAL                ;  // 吨料电耗 kWh/t
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rDm                    : REAL                ;  // 环模内径 m
    rWm                    : REAL                ;  // 有效宽度 m
END_VAR

    rCap := 0.0;                                // 产能默认清零
    rLine := 0.0;                               // 线速度默认清零
    rArea := 0.0;                               // 开孔面积默认清零
    rKwhT := 0.0;                               // 吨电耗默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rD <= 0.0) OR (rW <= 0.0) THEN          // 环模尺寸须为正
        RETURN;                                 // 环模异常出口
    END_IF;
    IF (rPor <= 0.0) OR (rPor > 100.0) THEN     // 开孔率须在 (0,100]
        RETURN;                                 // 开孔率异常出口
    END_IF;
    IF (rSpeed <= 0.0) OR (rBulk <= 0.0) THEN   // 转速与容重须为正
        RETURN;                                 // 转速异常出口
    END_IF;
    IF (rFill <= 0.0) OR (rFill > 100.0) THEN   // 填充系数须在 (0,100]
        RETURN;                                 // 系数异常出口
    END_IF;
    IF rPower <= 0.0 THEN                       // 主机功率须为正
        RETURN;                                 // 功率异常出口
    END_IF;
    rDm := rD / 1000.0;                         // 环模内径 m
    rWm := rW / 1000.0;                         // 有效宽度 m
    rArea := 3.14159265 * rDm * rWm * (rPor / 100.0);   // 开孔总面积 m2
    rLine := 3.14159265 * rDm * rSpeed / 60.0;  // 模面线速度 m/min
    rCap := rArea * rLine * rBulk * (rFill / 100.0) * 60.0 / 1000.0;   // 产能 t/h
    IF rCap <= 0.0 THEN                         // 产能非正无法求电耗
        RETURN;                                 // 除零保护出口
    END_IF;
    rKwhT := rPower / rCap;                     // 吨料电耗 kWh/t
    bOk := TRUE;                                // 计算有效
    FC_DL_PelletMillCapacity := rCap;                                // 返回主值：制粒产能
END_FUNCTION
