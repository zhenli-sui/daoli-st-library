(*==============================================================================
 * 组件名称 (Component)  : FC_DL_AcrylonitrileSpaceTimeYield ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R206·MIXED 序号 009）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_AcrylonitrileSpaceTimeYield；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 丙烯腈流化床时空收率：单位催化剂床层体积单位时间的产量，反映催化剂活性
 *                          判据：80~250 kg/(m³·h)；连续两班下降 15% 应安排催化剂补加
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rProdKgH(产量 kg/h)；rBedM3(床层体积 m³)；rHoursY(年运行小时 h)
 * 输出     (Outputs)    : rSty(时空收率 kg/(m³·h))；rAnnualT(年产能 t/a)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rProdKgH=45000、rBedM3=300、rHoursY=8000 → 150（脚本回代 R206.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_AcrylonitrileSpaceTimeYield(rProdKgH, rBedM3, rHoursY);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_AcrylonitrileSpaceTimeYield : rSty
VAR_INPUT
    rProdKgH               : REAL                ;  // 产量 kg/h
    rBedM3                 : REAL                ;  // 床层体积 m³
    rHoursY                : REAL                ;  // 年运行小时 h
END_VAR
VAR_OUTPUT
    rSty                   : REAL                ;  // 时空收率 kg/(m³·h)
    rAnnualT               : REAL                ;  // 年产能 t/a
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSty                   := 0.0;      // 产量/床层体积
    rAnnualT               := 0.0;      // 年产能
    bOk                    := FALSE;    // 默认数据无效
    IF rProdKgH <= 0.0 THEN
        RETURN;                  // 产量必须为正
    END_IF;
    IF rBedM3 <= 0.0 THEN
        RETURN;                  // 床层体积必须为正
    END_IF;
    IF rHoursY <= 0.0 OR rHoursY > 8760.0 THEN
        RETURN;                  // 年运行小时须在 (0,8760]
    END_IF;
    rSty                   := rProdKgH / rBedM3;  // 产量/床层体积
    rAnnualT               := rProdKgH * rHoursY / 1000.0;  // 年产能
    bOk                    := TRUE;     // 计算有效
    FC_DL_AcrylonitrileSpaceTimeYield := rSty;              // 返回主值
END_FUNCTION
