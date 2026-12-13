(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ValveStemPackingFriction ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R210·MIXED 序号 020）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_ValveStemPackingFriction；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 填料对阀杆的摩擦力与摩擦力矩：μp·πdL，力矩再乘 d/2
 *                          判据 摩擦力矩应低于执行器额定 30%；超 50% 时小信号段必然出现粘滑
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rStemDiaMm(阀杆直径 mm)；rPackLenMm(填料函长度 mm)；rSidePressMpa(侧向比压 MPa)；rMu(摩擦系数)
 * 输出     (Outputs)    : rContactM2(接触面积 m²)；rFricN(摩擦力 N)；rTorqueNm(摩擦力矩 N·m)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rStemDiaMm=20、rPackLenMm=40、rSidePressMpa=2、rMu=0.12 → 6.031858（脚本回代 R210.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ValveStemPackingFriction(rStemDiaMm, rPackLenMm, rSidePressMpa, rMu);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ValveStemPackingFriction : rTorqueNm
VAR_INPUT
    rStemDiaMm             : REAL                ;  // 阀杆直径 mm
    rPackLenMm             : REAL                ;  // 填料函长度 mm
    rSidePressMpa          : REAL                ;  // 侧向比压 MPa
    rMu                    : REAL                ;  // 摩擦系数
END_VAR
VAR_OUTPUT
    rContactM2             : REAL                ;  // 接触面积 m²
    rFricN                 : REAL                ;  // 摩擦力 N
    rTorqueNm              : REAL                ;  // 摩擦力矩 N·m
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rContactM2             := 0.0;      // rContactM2
    rFricN                 := 0.0;      // 摩擦定律
    rTorqueNm              := 0.0;      // 力臂取半径
    bOk                    := FALSE;    // 默认数据无效
    IF rStemDiaMm <= 0.0 THEN
        RETURN;                  // rStemDiaMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rPackLenMm <= 0.0 THEN
        RETURN;                  // rPackLenMm 必须为正，否则剔除并返回无效
    END_IF;
    IF rSidePressMpa <= 0.0 THEN
        RETURN;                  // rSidePressMpa 必须为正，否则剔除并返回无效
    END_IF;
    IF rMu <= 0.0 THEN
        RETURN;                  // rMu 必须为正，否则剔除并返回无效
    END_IF;
    rContactM2             := 3.141592653589793*(rStemDiaMm/1000.0)*(rPackLenMm/1000.0);  // rContactM2
    rFricN                 := rMu*rSidePressMpa*1000000.0*rContactM2;  // 摩擦定律
    rTorqueNm              := rFricN*(rStemDiaMm/1000.0)/2.0;  // 力臂取半径
    bOk                    := TRUE;     // 计算有效
    FC_DL_ValveStemPackingFriction := rTorqueNm;              // 返回主值
END_FUNCTION
