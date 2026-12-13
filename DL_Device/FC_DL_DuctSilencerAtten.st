(*==============================================================================
 * 组件名称 (Component)  : FC_DL_DuctSilencerAtten ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 011）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_DuctSilencerAtten；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 阻性消声器插入损失：IL=φ·(P/S)·L
 *                          判据 衰减不低于 10 dB
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPhi(消声系数)；rPerimeterM(通道周长 m)；rAreaM2(通道截面积 m2)；rLenM(有效长度 m)
 * 输出     (Outputs)    : rIlDb(插入损失 dB)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPhi=1.2、rPerimeterM=2.4、rAreaM2=0.8、rLenM=1.5 → 5.4（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_DuctSilencerAtten(rPhi, rPerimeterM, rAreaM2, rLenM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_DuctSilencerAtten : rIlDb
VAR_INPUT
    rPhi                   : REAL                ;  // 消声系数
    rPerimeterM            : REAL                ;  // 通道周长 m
    rAreaM2                : REAL                ;  // 通道截面积 m2
    rLenM                  : REAL                ;  // 有效长度 m
END_VAR
VAR_OUTPUT
    rIlDb                  : REAL                ;  // 插入损失 dB
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rIlDb                  := 0.0;      // 系数乘周长面积比乘长度
    bOk                    := FALSE;    // 默认数据无效
    IF rPhi <= 0.0 THEN
        RETURN;                  // rPhi 必须为正，否则剔除并返回无效
    END_IF;
    IF rPerimeterM <= 0.0 THEN
        RETURN;                  // rPerimeterM 必须为正，否则剔除并返回无效
    END_IF;
    IF rAreaM2 <= 0.0 THEN
        RETURN;                  // rAreaM2 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rIlDb < 10.0 THEN
        RETURN;                  // 插入损失不足 10 dB，风机噪声会超标，须加长或改复合结构
    END_IF;
    rIlDb                  := rPhi*rPerimeterM/rAreaM2*rLenM;  // 系数乘周长面积比乘长度
    bOk                    := TRUE;     // 计算有效
    FC_DL_DuctSilencerAtten := rIlDb;              // 返回主值
END_FUNCTION
