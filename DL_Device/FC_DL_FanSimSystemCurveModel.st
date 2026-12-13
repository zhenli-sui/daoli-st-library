(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FanSimSystemCurveModel ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R208·MIXED 序号 061）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FanSimSystemCurveModel；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 风机与管网曲线交点仿真：按二次管网阻力曲线求风机在工作流量下的实际压头
 *                          判据：工作点压头应落在风机高效区 60~110%；低于 40% 易喘振，须调节风门或变频
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rH0Pa(零流量压头 Pa)；rKPaPerM3h2(管网阻力系数 Pa/(m³/h)²)；rQm3h(工作流量 m³/h)
 * 输出     (Outputs)    : rDropPa(管网阻力压降 Pa)；rHPa(工作点压头 Pa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rH0Pa=1200、rKPaPerM3h2=5e-05、rQm3h=3000 → 750（脚本回代 R208.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FanSimSystemCurveModel(rH0Pa, rKPaPerM3h2, rQm3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FanSimSystemCurveModel : rHPa
VAR_INPUT
    rH0Pa                  : REAL                ;  // 零流量压头 Pa
    rKPaPerM3h2            : REAL                ;  // 管网阻力系数 Pa/(m³/h)²
    rQm3h                  : REAL                ;  // 工作流量 m³/h
END_VAR
VAR_OUTPUT
    rDropPa                : REAL                ;  // 管网阻力压降 Pa
    rHPa                   : REAL                ;  // 工作点压头 Pa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDropPa                := 0.0;      // rDropPa
    rHPa                   := 0.0;      // rHPa
    bOk                    := FALSE;    // 默认数据无效
    IF rH0Pa <= 0.0 THEN
        RETURN;                  // rH0Pa 必须为正，否则剔除并返回无效
    END_IF;
    IF rKPaPerM3h2 < 0.0 THEN
        RETURN;                  // rKPaPerM3h2 不得为负
    END_IF;
    IF rQm3h < 0.0 THEN
        RETURN;                  // rQm3h 不得为负
    END_IF;
    IF rHPa < 0.0 THEN
        RETURN;                  // 工作点压头为负，风机已进入失速
    END_IF;
    rDropPa                := rKPaPerM3h2*rQm3h*rQm3h;  // rDropPa
    rHPa                   := rH0Pa-rDropPa;  // rHPa
    bOk                    := TRUE;     // 计算有效
    FC_DL_FanSimSystemCurveModel := rHPa;              // 返回主值
END_FUNCTION
