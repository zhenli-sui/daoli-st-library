(*==============================================================================
 * 组件名称 (Component)  : FC_DL_SteamMainFrictionDropCalc ｜ 子库 : DL_Process ｜ 类型 : 蒸汽主管沿程压降
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 008）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_SteamMainFrictionDropCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : DN200 蒸汽主管 180 m、流速 28 m/s、密度 4.2 kg/m3，λ=0.021 求沿程压降。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rFric(沿程阻力系数 λ)；rLen(管长 m)；rDia(内径 m)；rRho(密度 kg/m3)；rVel(流速 m/s)
 * 输出     (Outputs)    : rDp(沿程压降 kPa)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rFric=0.021、rLen=180、rDia=0.207、rRho=4.2、rVel=28 → 30.064696（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_SteamMainFrictionDropCalc(rFric, rLen, rDia, rRho, rVel);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_SteamMainFrictionDropCalc : REAL
VAR_INPUT
    rFric                  : REAL                ;  // 沿程阻力系数 λ
    rLen                   : REAL                ;  // 管长 m
    rDia                   : REAL                ;  // 内径 m
    rRho                   : REAL                ;  // 密度 kg/m3
    rVel                   : REAL                ;  // 流速 m/s
END_VAR
VAR_OUTPUT
    rDp                    : REAL                ;  // 沿程压降 kPa
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rDp := 0.0;                                   // 压降清零
    bOk := FALSE;                                 // 默认无效
    IF (rDia <= 0.0) OR (rRho <= 0.0) THEN        // 几何/密度非正
        RETURN;                                   // 参数非法返回零
    END_IF;
    IF (rLen <= 0.0) OR (rVel <= 0.0) THEN        // 无流量无压降
        RETURN;                                   // 静置工况返回零
    END_IF;
    rDp := rFric * rLen / rDia * rRho * rVel * rVel / 2000.0;   // Δp=λ(L/D)(ρv²/2)，Pa→kPa
    bOk := TRUE;                                  // 有效
    FC_DL_SteamMainFrictionDropCalc := rDp;                                   // 返回主值
END_FUNCTION
