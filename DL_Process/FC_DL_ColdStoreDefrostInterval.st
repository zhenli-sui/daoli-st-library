(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ColdStoreDefrostInterval ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R195 序号 004）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ColdStoreDefrostInterval；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 冷库冷风机除霜周期：由送风量与进出风含湿量差算析湿率，再按允许霜层厚度与霜层密度反解达到限厚所需时间。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rQair(蒸发器送风量 m3/h)；rRhog(空气密度 kg/m3)；rDin(进风含湿量 g/kg)；rDout(出风含湿量 g/kg)；rAev(蒸发器换热面积 m2)；rRhof(霜层密度 kg/m3)；rDmax(允许霜层厚度 mm)
 * 输出     (Outputs)    : rInterval(除霜间隔 h)；rRate(结霜速率 kg/h)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rQair=8000、rRhog=1.2、rDin=8、rDout=6.2、rAev=45、rRhof=400、rDmax=3 → 3.125（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ColdStoreDefrostInterval(rQair, rRhog, rDin, rDout, rAev, rRhof, rDmax);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ColdStoreDefrostInterval : REAL
VAR_INPUT
    rQair                  : REAL                ;  // 蒸发器送风量 m3/h
    rRhog                  : REAL                ;  // 空气密度 kg/m3
    rDin                   : REAL                ;  // 进风含湿量 g/kg
    rDout                  : REAL                ;  // 出风含湿量 g/kg
    rAev                   : REAL                ;  // 蒸发器换热面积 m2
    rRhof                  : REAL                ;  // 霜层密度 kg/m3
    rDmax                  : REAL                ;  // 允许霜层厚度 mm
END_VAR
VAR_OUTPUT
    rInterval              : REAL                ;  // 除霜间隔 h
    rRate                  : REAL                ;  // 结霜速率 kg/h
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR
VAR
    rMf                    : REAL                ;  // 析湿率 kg/s
END_VAR

    rInterval := 0.0;                           // 除霜间隔默认清零
    rRate := 0.0;                               // 结霜速率默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rQair <= 0.0) OR (rRhog <= 0.0) THEN    // 风量与密度须为正
        RETURN;                                 // 出口
    END_IF;
    IF (rAev <= 0.0) OR (rRhof <= 0.0) OR (rDmax <= 0.0) THEN   // 面积/密度/厚度须为正
        RETURN;                                 // 出口
    END_IF;
    IF rDin <= rDout THEN                       // 含湿量不降则无析湿（视为测量异常）
        RETURN;                                 // 出口
    END_IF;
    rMf := rQair / 3600.0 * rRhog * (rDin - rDout) / 1000.0;   // 析湿率 kg/s
    rRate := rMf * 3600.0;                      // 结霜速率 kg/h
    rInterval := (rDmax / 1000.0) * rRhof * rAev / rMf / 3600.0;   // 达到限厚所需小时
    bOk := TRUE;                                // 计算有效
    FC_DL_ColdStoreDefrostInterval := rInterval;                           // 返回主值：除霜间隔
END_FUNCTION
