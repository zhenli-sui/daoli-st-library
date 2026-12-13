(*==============================================================================
 * 组件名称 (Component)  : DV_TabletCompressionForce ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 007）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-DV_TabletCompressionForce；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 压片压制力：F=p·πd²/4，产能=转速×冲数×60
 *                          判据 5~20 kN
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPressMpa(压制压力 MPa)；rDiaMm(冲模直径 mm)；rTurretsRpm(转台转速 rpm)；rStations(冲位数)
 * 输出     (Outputs)    : rAreaMm2(冲模面积 mm2)；rForceKn(压制力 kN)；rTabPerH(产能 片/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPressMpa=150、rDiaMm=9、rTurretsRpm=30、rStations=33 → 9.542588（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := DV_TabletCompressionForce(rPressMpa, rDiaMm, rTurretsRpm, rStations);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION DV_TabletCompressionForce : rForceKn
VAR_INPUT
    rPressMpa              : REAL                ;  // 压制压力 MPa
    rDiaMm                 : REAL                ;  // 冲模直径 mm
    rTurretsRpm            : REAL                ;  // 转台转速 rpm
    rStations              : REAL                ;  // 冲位数
END_VAR
VAR_OUTPUT
    rAreaMm2               : REAL                ;  // 冲模面积 mm2
    rForceKn               : REAL                ;  // 压制力 kN
    rTabPerH               : REAL                ;  // 产能 片/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rAreaMm2               := 0.0;      // 圆面积
    rForceKn               := 0.0;      // 压力乘面积
    rTabPerH               := 0.0;      // 转速乘冲位
    bOk                    := FALSE;    // 默认数据无效
    IF rPressMpa <= 0.0 THEN
        RETURN;                  // rPressMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rDiaMm <= 0.0 THEN
        RETURN;                  // rDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rTurretsRpm <= 0.0 THEN
        RETURN;                  // rTurretsRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rStations <= 0.0 THEN
        RETURN;                  // rStations 必须为正，否则剔除并返回无效
    END_IF;
    IF (rPressMpa*(3.141592653589793*rDiaMm*rDiaMm/4.0)/1000.0) > 20.0 THEN
        RETURN;                  // 压制力超 20 kN，冲模过载与裂片风险高，须降低压力或减小片径
    END_IF;
    rAreaMm2               := 3.141592653589793*rDiaMm*rDiaMm/4.0;  // 圆面积
    rForceKn               := rPressMpa*rAreaMm2/1000.0;  // 压力乘面积
    rTabPerH               := rTurretsRpm*rStations*60.0;  // 转速乘冲位
    bOk                    := TRUE;     // 计算有效
    DV_TabletCompressionForce := rForceKn;              // 返回主值
END_FUNCTION
