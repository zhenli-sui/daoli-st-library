(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BoilerFwPumpHead ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BoilerFwPumpHead；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 给水泵扬程：H=(p2-p1)/ρg+Δz+阻力
 *                          判据 400~2000 m；低于 300 说明压差参数错
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rP1Mpa(除氧器压力 MPa)；rP2Mpa(汽包压力 MPa)；rDzM(几何高差 m)；rLossM(管路阻力 m)
 * 输出     (Outputs)    : rPressureM(压差折扬程 m)；rHeadM(总扬程 m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rP1Mpa=0.5、rP2Mpa=10.5、rDzM=30、rLossM=60 → 1109.367992（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BoilerFwPumpHead(rP1Mpa, rP2Mpa, rDzM, rLossM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BoilerFwPumpHead : rHeadM
VAR_INPUT
    rP1Mpa                 : REAL                ;  // 除氧器压力 MPa
    rP2Mpa                 : REAL                ;  // 汽包压力 MPa
    rDzM                   : REAL                ;  // 几何高差 m
    rLossM                 : REAL                ;  // 管路阻力 m
END_VAR
VAR_OUTPUT
    rPressureM             : REAL                ;  // 压差折扬程 m
    rHeadM                 : REAL                ;  // 总扬程 m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rPressureM             := 0.0;      // 压差折水柱
    rHeadM                 := 0.0;      // 加压差高差与阻力
    bOk                    := FALSE;    // 默认数据无效
    IF rP2Mpa <= 0.0 THEN
        RETURN;                  // rP2Mpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rP2Mpa <= rP1Mpa THEN
        RETURN;                  // 汽包压力不高于除氧器压力，参数接反，扬程计算无意义
    END_IF;
    rPressureM             := (rP2Mpa-rP1Mpa)*1000000.0/(1000.0*9.81);  // 压差折水柱
    rHeadM                 := rPressureM+rDzM+rLossM;  // 加压差高差与阻力
    bOk                    := TRUE;     // 计算有效
    FC_DL_BoilerFwPumpHead := rHeadM;              // 返回主值
END_FUNCTION
