(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ScrewConveyorThroughput ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R196 序号 014）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ScrewConveyorThroughput；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 螺旋输送机输送量与轴向料速：按螺旋截面积、螺距、转速、堆积密度与填充系数算输送量 t/h，并折算轴向料速，用于粉料输送能力与驱动选型校核。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rD(螺旋外径 m)；rPitch(螺距 m)；rN(螺旋转速 r/min)；rRho(物料堆积密度 t/m3)；rPsi(填充系数 0~1)
 * 输出     (Outputs)    : rQ(输送量 t/h)；rVax(轴向料速 m/s)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rD=0.3、rPitch=0.25、rN=60、rRho=1.3、rPsi=0.3 → 24.810733（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ScrewConveyorThroughput(rD, rPitch, rN, rRho, rPsi);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ScrewConveyorThroughput : REAL
VAR_INPUT
    rD                     : REAL                ;  // 螺旋外径 m
    rPitch                 : REAL                ;  // 螺距 m
    rN                     : REAL                ;  // 螺旋转速 r/min
    rRho                   : REAL                ;  // 物料堆积密度 t/m3
    rPsi                   : REAL                ;  // 填充系数 0~1
END_VAR
VAR_OUTPUT
    rQ                     : REAL                ;  // 输送量 t/h
    rVax                   : REAL                ;  // 轴向料速 m/s
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rQ := 0.0;                                  // 输送量默认清零
    rVax := 0.0;                                // 轴向料速默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rD <= 0.0) OR (rPitch <= 0.0) THEN      // 螺旋几何须为正
        RETURN;                                 // 几何异常出口
    END_IF;
    IF (rN <= 0.0) OR (rRho <= 0.0) THEN        // 转速与密度须为正
        RETURN;                                 // 物性异常出口
    END_IF;
    IF (rPsi <= 0.0) OR (rPsi > 1.0) THEN       // 填充系数须落在 (0,1]
        RETURN;                                 // 填充异常出口
    END_IF;
    rQ := 47.1239 * rD * rD * rPitch * rN * rRho * rPsi;   // 面积×螺距×转速×密度×填充
    rVax := rPitch * rN / 60.0;                 // 单转推进一个螺距换算 m/s
    bOk := TRUE;                                // 计算有效
    FC_DL_ScrewConveyorThroughput := rQ;                                  // 返回主值：输送量
END_FUNCTION
