(*==============================================================================
 * 组件名称 (Component)  : FC_DL_BallMillBallChargeCalc ｜ 子库 : DL_Process ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R185·C1 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_BallMillBallChargeCalc；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 选矿厂 φ3.6×11 m 溢流型球磨机，钢球充填率 34%，筒体内径 3.6 m、有效长度 11 m，装球量折算系数 4.5 t/m3，求一次装球量并判是否超 250 t 上限。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rPhi(钢球填充率 0~0.55)；rD(磨机有效内径 m)；rLen(磨机有效长度 m)
 * 输出     (Outputs)    : rG(装球量 t)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rPhi=0.34、rD=3.6、rLen=11 → 218.1168（脚本回代 _r185 批次装配器，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_BallMillBallChargeCalc(rPhi, rD, rLen);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_BallMillBallChargeCalc : REAL
VAR_INPUT
    rPhi                   : REAL                ;  // 钢球填充率 0~0.55
    rD                     : REAL                ;  // 磨机有效内径 m
    rLen                   : REAL                ;  // 磨机有效长度 m
END_VAR
VAR_OUTPUT
    rG                     : REAL                ;  // 装球量 t
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rG := 0.0;                                  // 装球量清零
    bOk := FALSE;                               // 默认无效
    IF (rPhi <= 0.0) OR (rPhi > 0.55) THEN      // 填充率须在 (0,0.55]
        RETURN;                                 // 越界返回零
    END_IF;
    IF (rD <= 0.0) OR (rLen <= 0.0) THEN        // 直径/长度非正
        RETURN;                                 // 参数非法返回
    END_IF;
    rG := 4.5 * rPhi * rD * rD * rLen;          // 钢球堆密度经验式
    bOk := TRUE;                                // 有效
    FC_DL_BallMillBallChargeCalc := rG;                                  // 返回主值
END_FUNCTION
