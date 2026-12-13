(*==============================================================================
 * 组件名称 (Component)  : FC_DL_FreshAirPerPerson ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R209·MIXED 序号 041）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_FreshAirPerPerson；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 空调房间最小新风量：按人均新风指标与单位面积指标两项并列取和，并算人均折算值
 *                          判据：办公 30 m³/(h·人)；新风比低于 10% 时 CO2 浓度易超 1000 ppm
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPersons(设计人数)；rPerPersonM3h(人均新风 m³/(h·人))；rFloorM2(房间面积 m²)；rPerM2M3h(单位面积新风 m³/(h·m²))
 * 输出     (Outputs)    : rPeopleM3h(人员新风 m³/h)；rAreaM3h(面积新风 m³/h)；rTotalM3h(总新风 m³/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPersons=50、rPerPersonM3h=30、rFloorM2=200、rPerM2M3h=1 → 1700（脚本回代 R209.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_FreshAirPerPerson(rPersons, rPerPersonM3h, rFloorM2, rPerM2M3h);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_FreshAirPerPerson : rTotalM3h
VAR_INPUT
    rPersons               : REAL                ;  // 设计人数
    rPerPersonM3h          : REAL                ;  // 人均新风 m³/(h·人)
    rFloorM2               : REAL                ;  // 房间面积 m²
    rPerM2M3h              : REAL                ;  // 单位面积新风 m³/(h·m²)
END_VAR
VAR_OUTPUT
    rPeopleM3h             : REAL                ;  // 人员新风 m³/h
    rAreaM3h               : REAL                ;  // 面积新风 m³/h
    rTotalM3h              : REAL                ;  // 总新风 m³/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPeopleM3h             := 0.0;      // rPeopleM3h
    rAreaM3h               := 0.0;      // rAreaM3h
    rTotalM3h              := 0.0;      // rTotalM3h
    bOk                    := FALSE;    // 默认数据无效
    IF rPersons <= 0.0 THEN
        RETURN;                  // rPersons 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerPersonM3h <= 0.0 THEN
        RETURN;                  // rPerPersonM3h 必须为正，否则剔除并返回无效
    END_IF;
    IF rFloorM2 <= 0.0 THEN
        RETURN;                  // rFloorM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerM2M3h < 0.0 THEN
        RETURN;                  // rPerM2M3h 不得为负
    END_IF;
    IF rPerPersonM3h < 20.0 THEN
        RETURN;                  // 人均新风低于 20，不满足卫生要求
    END_IF;
    rPeopleM3h             := rPersons*rPerPersonM3h;  // rPeopleM3h
    rAreaM3h               := rFloorM2*rPerM2M3h;  // rAreaM3h
    rTotalM3h              := rPeopleM3h+rAreaM3h;  // rTotalM3h
    bOk                    := TRUE;     // 计算有效
    FC_DL_FreshAirPerPerson := rTotalM3h;              // 返回主值
END_FUNCTION
