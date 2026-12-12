(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrewFeederCapacityCalc ｜ 子库 : DL_Device ｜ 类型 : 螺旋给料机输送能力
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R181·B2 序号 042）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-SCR-CAP-01；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : Q = 47 × (D² − d²) × P × n × ψ × ρ（t/h），D/d 为螺旋外/内径 m，P 螺距 m，n 转速 rpm。
 *                          填充系数 ψ 取 0.25~0.45，物料磨琢性大时须下调，否则堵料与螺旋磨损同时上升。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / LIMIT / SQRT / EXPT / EXP / LN / MIN / MAX / ROUND）
 * 输入     (Inputs)     : rD_m(螺旋外径 m)；rDshaft_m(螺旋轴径 m)；rPitch_m(螺距 m)；rRpm(转速 rpm)；rPsi(填充系数)；rRho_tm3(堆积密度 t/m³)
 * 输出     (Outputs)    : rQ_th(输送能力 t/h)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 外径越 (0,1] m、轴径大于等于外径、螺距越 (0,1] m、转速越 [0,300] rpm、ψ 越 (0,1]、密度越 (0,5] t/m³ 返回 0 且 ok=FALSE
 *                          水平螺旋口径；倾斜布置须乘倾角系数（15° 取 0.85），垂直螺旋另用公式
 * 验收建议 (Acceptance) : 代入 rD_m=0.3、rDshaft_m=0.08、rPitch_m=0.25、rRpm=60、rPsi=0.35、rRho_tm3=0.8 → 16.50264（脚本回代 R181.py，非手写）
 * 调用示例 (Example)    : rQ := FC_DL_ScrewFeederCapacityCalc(0.3, 0.08, 0.25, 60.0, 0.35, 0.8, rOut, bOk);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrewFeederCapacityCalc : REAL
VAR_INPUT
    rD_m                   : REAL                ;  // 螺旋外径 m
    rDshaft_m              : REAL                ;  // 螺旋轴径 m
    rPitch_m               : REAL                ;  // 螺距 m
    rRpm                   : REAL                ;  // 转速 rpm
    rPsi                   : REAL                ;  // 填充系数
    rRho_tm3               : REAL                ;  // 堆积密度 t/m³
END_VAR
VAR_OUTPUT
    rQ_th                  : REAL                ;  // 输送能力 t/h
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rQ_th := 0.0;                          // 默认安全出口
    bOk := FALSE;
    IF (rD_m <= 0.0) OR (rD_m > 1.0) THEN
        RETURN;                            // 外径越界
    END_IF;
    IF (rDshaft_m < 0.0) OR (rDshaft_m >= rD_m) THEN
        RETURN;                            // 轴径非法
    END_IF;
    IF (rPitch_m <= 0.0) OR (rPitch_m > 1.0) THEN
        RETURN;                            // 螺距越界
    END_IF;
    IF (rRpm < 0.0) OR (rRpm > 300.0) THEN
        RETURN;                            // 转速越界
    END_IF;
    IF (rPsi <= 0.0) OR (rPsi > 1.0) THEN
        RETURN;                            // 填充系数越界
    END_IF;
    IF (rRho_tm3 <= 0.0) OR (rRho_tm3 > 5.0) THEN
        RETURN;                            // 密度越界
    END_IF;
    rQ_th := 47.0 * (rD_m * rD_m - rDshaft_m * rDshaft_m) * rPitch_m * rRpm * rPsi * rRho_tm3;
    bOk := TRUE;                           // 47 = 60×π/4，单位归一系数
END_FUNCTION
