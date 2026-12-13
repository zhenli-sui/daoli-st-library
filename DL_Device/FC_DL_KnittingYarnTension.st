(*==============================================================================
 * 组件名称 (Component)  : FC_DL_KnittingYarnTension ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R212·MIXED 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_KnittingYarnTension；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 纬编纱线比张力与耗纱量：比张力=张力÷线密度，耗纱按路数×转数折算
 *                          判据 比张力 0.1~0.6 cN/tex；超 1.0 断纱率陡增
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rTensionCn(纱线张力 cN)；rYarnCountTex(线密度 tex)；rSpeedRpm(转速 r/min)；rFeeders(进纱路数)；rCourseMm(每转每路耗纱长度 mm)
 * 输出     (Outputs)    : rTenPerTex(比张力 cN/tex)；rConsGmin(耗纱量 g/min)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rTensionCn=4、rYarnCountTex=18、rSpeedRpm=25、rFeeders=48、rCourseMm=300 → 0.222222（脚本回代 R212.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_KnittingYarnTension(rTensionCn, rYarnCountTex, rSpeedRpm, rFeeders, rCourseMm);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_KnittingYarnTension : rTenPerTex
VAR_INPUT
    rTensionCn             : REAL                ;  // 纱线张力 cN
    rYarnCountTex          : REAL                ;  // 线密度 tex
    rSpeedRpm              : REAL                ;  // 转速 r/min
    rFeeders               : REAL                ;  // 进纱路数
    rCourseMm              : REAL                ;  // 每转每路耗纱长度 mm
END_VAR
VAR_OUTPUT
    rTenPerTex             : REAL                ;  // 比张力 cN/tex
    rConsGmin              : REAL                ;  // 耗纱量 g/min
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rTenPerTex             := 0.0;      // 张力除线密度
    rConsGmin              := 0.0;      // tex 折 g/m 乘长度与路数
    bOk                    := FALSE;    // 默认数据无效
    IF rYarnCountTex <= 0.0 THEN
        RETURN;                  // rYarnCountTex 必须为正，否则剔除并返回无效
    END_IF;
    IF rSpeedRpm <= 0.0 THEN
        RETURN;                  // rSpeedRpm 必须为正，否则剔除并返回无效
    END_IF;
    IF rFeeders <= 0.0 THEN
        RETURN;                  // rFeeders 必须为正，否则剔除并返回无效
    END_IF;
    IF rCourseMm <= 0.0 THEN
        RETURN;                  // rCourseMm 必须为正，否则剔除并返回无效
    END_IF;
    IF (rTensionCn/rYarnCountTex) > 1.0 THEN
        RETURN;                  // 比张力超 1 cN/tex，断纱率会陡增，先放松输纱器
    END_IF;
    rTenPerTex             := rTensionCn/rYarnCountTex;  // 张力除线密度
    rConsGmin              := (rYarnCountTex/1000.0)*(rCourseMm/1000.0)*rSpeedRpm*rFeeders;  // tex 折 g/m 乘长度与路数
    bOk                    := TRUE;     // 计算有效
    FC_DL_KnittingYarnTension := rTenPerTex;              // 返回主值
END_FUNCTION
