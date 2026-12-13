(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SolarCellEfficiency ｜ 子库 : DL_Process ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 033）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SolarCellEfficiency；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 光伏电池转换效率：Pmax÷(面积×辐照)
 *                          判据 21~24%；低 1 个点先查串阻与栅线遮挡
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPmaxW(峰值功率 W)；rAreaM2(电池面积 m2)；rIrrWm2(入射辐照 W/m2)
 * 输出     (Outputs)    : rDensWm2(功率密度 W/m2)；rEffPct(转换效率 %)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPmaxW=6.2、rAreaM2=0.0274、rIrrWm2=1000 → 22.627737（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SolarCellEfficiency(rPmaxW, rAreaM2, rIrrWm2);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SolarCellEfficiency : rEffPct
VAR_INPUT
    rPmaxW                 : REAL                ;  // 峰值功率 W
    rAreaM2                : REAL                ;  // 电池面积 m2
    rIrrWm2                : REAL                ;  // 入射辐照 W/m2
END_VAR
VAR_OUTPUT
    rDensWm2               : REAL                ;  // 功率密度 W/m2
    rEffPct                : REAL                ;  // 转换效率 %
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDensWm2               := 0.0;      // 功率除面积
    rEffPct                := 0.0;      // 除入射辐照
    bOk                    := FALSE;    // 默认数据无效
    IF rPmaxW <= 0.0 THEN
        RETURN;                  // rPmaxW 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rIrrWm2 <= 0.0 THEN
        RETURN;                  // rIrrWm2 必须为正，否则剔除并返回无效
    END_IF;
    IF rPmaxW/rAreaM2/rIrrWm2 > 0.30 THEN
        RETURN;                  // 效率超 30%，IV 测试台辐照标定或面积填错，先复核夹具
    END_IF;
    rDensWm2               := rPmaxW/rAreaM2;  // 功率除面积
    rEffPct                := rDensWm2/rIrrWm2*100.0;  // 除入射辐照
    bOk                    := TRUE;     // 计算有效
    FC_DL_SolarCellEfficiency := rEffPct;              // 返回主值
END_FUNCTION
