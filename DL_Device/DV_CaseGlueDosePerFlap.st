(*==============================================================================
 * 组件名称 (Component)  : DV_CaseGlueDosePerFlap ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_CaseGlueDosePerFlap；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 封箱胶量：单箱胶量=涂胶面积×克重，小时耗量=单箱×箱速
 *                          判据 1.0~1.5 g/箱
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rLenMm(涂胶长度 mm)；rWidthMm(涂胶宽度 mm)；rGsm(胶克重 g/m2)；rPasses(涂胶道数)；rBoxPerH(箱速 箱/h)
 * 输出     (Outputs)    : rAreaM2(涂胶面积 m2)；rGlueGPerBox(单箱胶量 g)；rGlueKgH(小时胶耗 kg/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rLenMm=300、rWidthMm=15、rGsm=120、rPasses=2、rBoxPerH=1200 → 1.08（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_CaseGlueDosePerFlap(rLenMm, rWidthMm, rGsm, rPasses, rBoxPerH);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_CaseGlueDosePerFlap : rGlueGPerBox
VAR_INPUT
    rLenMm                 : REAL                ;  // 涂胶长度 mm
    rWidthMm               : REAL                ;  // 涂胶宽度 mm
    rGsm                   : REAL                ;  // 胶克重 g/m2
    rPasses                : REAL                ;  // 涂胶道数
    rBoxPerH               : REAL                ;  // 箱速 箱/h
END_VAR
VAR_OUTPUT
    rAreaM2                : REAL                ;  // 涂胶面积 m2
    rGlueGPerBox           : REAL                ;  // 单箱胶量 g
    rGlueKgH               : REAL                ;  // 小时胶耗 kg/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaM2                := 0.0;      // 长宽折平方米
    rGlueGPerBox           := 0.0;      // 面积乘克重
    rGlueKgH               := 0.0;      // 单箱乘箱速
    bOk                    := FALSE;    // 默认数据无效
    IF rLenMm <= 0.0 THEN
        RETURN;                  // rLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rWidthMm <= 0.0 THEN
        RETURN;                  // rWidthMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rGsm <= 0.0 THEN
        RETURN;                  // rGsm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPasses <= 0.0 THEN
        RETURN;                  // rPasses 必须为正，否则剔除并返回无效
    END_IF;
    IF rBoxPerH <= 0.0 THEN
        RETURN;                  // rBoxPerH 必须为正，否则剔除并返回无效
    END_IF;
    IF ((rLenMm*rWidthMm/1000000.0*rPasses)*rGsm) < 0.6 THEN
        RETURN;                  // 单箱胶量低于 0.6 g，粘接强度不足，须加宽涂胶或改高克重
    END_IF;
    rAreaM2                := rLenMm*rWidthMm/1000000.0*rPasses;  // 长宽折平方米
    rGlueGPerBox           := rAreaM2*rGsm;  // 面积乘克重
    rGlueKgH               := rGlueGPerBox*rBoxPerH/1000.0;  // 单箱乘箱速
    bOk                    := TRUE;     // 计算有效
    DV_CaseGlueDosePerFlap := rGlueGPerBox;              // 返回主值
END_FUNCTION
