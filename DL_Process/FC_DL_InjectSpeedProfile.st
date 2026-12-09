(*==============================================================================
 * 组件名称 (Component)  : FC_DL_InjectSpeedProfile
 * 所属子库 (Sublibrary) : DL_Process ｜ 类型 (Type) : FC
 * 溯源 (Origin)         : 道莅自研 clean-room（注射速度曲线）｜ License MIT
 * 装配说明 (Assembly)   : 声明+实现体合一；无外部依赖，可逐件单编
 * 适配范围 (Scope)      : IEC 61131-3 ST；注塑/挤出；单位由调用方统一（速度 mm/s、压力 bar、位置 mm、时间 s、温度 degC）
 * 质量 (Quality)        : T2（参数说明齐备；T3 运行测试待 MAINTAIN 班执行）
 * 轮次 (Round)          : R171-VENDORLIB ｜ 免责 (Notice) : 算法语义取自公开资料，
 *                         实现为道莅独立编写，未复制任何厂商库代码
 *============================================================================*)
FUNCTION FC_DL_InjectSpeedProfile : REAL
VAR_INPUT
    rPos         : REAL;   // 螺杆当前位置 mm
    rPosStart    : REAL;   // 曲线起点位置 mm
    rPosEnd      : REAL;   // 曲线终点位置 mm
    rSpeedStart  : REAL;   // 起点速度 mm/s
    rSpeedEnd    : REAL;   // 终点速度 mm/s
    iSegs        : DINT;   // 分段数（1=线性；>1=分段线性折线）
END_VAR
VAR_OUTPUT
    rSpeed       : REAL;   // 当前位置对应速度 mm/s
    iSeg        : DINT;   // 当前所在段号（从 0 起）
END_VAR
VAR
    rSpan        : REAL;   // 位置区间
    rRatio       : REAL;   // 归一化位置 0..1
    rSegPos      : REAL;   // 段内归一化位置
    rSegLo       : REAL;   // 段起点速度
    rSegHi       : REAL;   // 段终点速度
END_VAR
    rSpeed := rSpeedStart;
    iSeg := 0;
    rSpan := rPosEnd - rPosStart;
    // 区间退化时直接返回起点速度，避免除零
    IF rSpan <= 0.0001 OR iSegs < 1 THEN
        rSpeed := rSpeedStart;
    ELSE
        rRatio := (rPos - rPosStart) / rSpan;
        // 归一化位置限幅
        IF rRatio < 0.0 THEN
            rRatio := 0.0;
        END_IF;
        IF rRatio > 1.0 THEN
            rRatio := 1.0;
        END_IF;
        // 分段折线：把 0..1 切成 iSegs 段，段内线性插值
        rSegPos := rRatio * DINT_TO_REAL(iSegs);
        iSeg := REAL_TO_DINT(rSegPos);
        // 段号不得越界（rRatio=1 时落在最后一段）
        IF iSeg >= iSegs THEN
            iSeg := iSegs - 1;
        END_IF;
        IF iSeg < 0 THEN
            iSeg := 0;
        END_IF;
        // 段内归一化位置 = 小数部分
        rSegPos := rSegPos - DINT_TO_REAL(iSeg);
        rSegLo := rSpeedStart + (rSpeedEnd - rSpeedStart) * DINT_TO_REAL(iSeg) / DINT_TO_REAL(iSegs);
        rSegHi := rSpeedStart + (rSpeedEnd - rSpeedStart) * DINT_TO_REAL(iSeg + 1) / DINT_TO_REAL(iSegs);
        rSpeed := rSegLo + (rSegHi - rSegLo) * rSegPos;
    END_IF;
END_FUNCTION
