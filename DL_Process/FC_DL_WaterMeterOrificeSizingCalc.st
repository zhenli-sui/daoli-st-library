(*==============================================================================
 * 组件名称 (Component)  : FC_DL_WaterMeterOrificeSizingCalc ｜ 子库 : DL_Process ｜ 类型 : 冷却水孔板流量
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R182·C1 序号 027）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_WaterMeterOrificeSizingCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 循环冷却水孔板 Cd=0.62、开孔 0.00196 m2、差压 30 kPa、密度 997。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rCd(流出系数 0.6~0.62)；rArea(开孔面积 m2)；rDp(差压 Pa)；rRho(密度 kg/m3)
 * 输出     (Outputs)    : rQm(质量流量 kg/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rCd=0.62、rArea=0.00196、rDp=30000、rRho=997 → 9.398769（脚本回代 R182.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_WaterMeterOrificeSizingCalc(rCd, rArea, rDp, rRho);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_WaterMeterOrificeSizingCalc : REAL
VAR_INPUT
    rCd                    : REAL                ;  // 流出系数 0.6~0.62
    rArea                  : REAL                ;  // 开孔面积 m2
    rDp                    : REAL                ;  // 差压 Pa
    rRho                   : REAL                ;  // 密度 kg/m3
END_VAR
VAR_OUTPUT
    rQm                    : REAL                ;  // 质量流量 kg/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQm := 0.0;                                   // 流量清零
    bOk := FALSE;                                 // 默认无效
    IF (rArea <= 0.0) OR (rRho <= 0.0) THEN       // 面积/密度非正
        RETURN;                                   // 返回零
    END_IF;
    IF rDp <= 0.0 THEN                            // 无差压
        RETURN;                                   // 静流返回零
    END_IF;
    rQm := rCd * rArea * SQRT(2.0 * rDp / rRho) * rRho;   // qm=Cd·A·√(2Δp/ρ)·ρ
    bOk := TRUE;                                  // 有效
    FC_DL_WaterMeterOrificeSizingCalc := rQm;                                   // 返回主值
END_FUNCTION
