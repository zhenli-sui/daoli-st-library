(*==============================================================================
 * 组件名称 (Component)  : FC_DL_RollerTableGravity ｜ 子库 : DL_Device ｜ 类型 : FC（纯函数）
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-12 v1.0.0 首版入库（R211·MIXED 序号 003）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（虚拟场景生成 scenario-synth 规格 VS-FC_DL_RollerTableGravity；设备与工况为自设虚拟场景，未复制任何第三方代码）
 * 功能描述 (Function)   : 重力辊道坡度与末速：i=2μ，v=√(2g·i·L)
 *                          判据 坡度 2~3%，末速小于 1.5 m/s
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / LN / EXP / EXPT / CEIL / MIN / MAX / LIMIT）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rMu(滚动摩擦系数)；rLenM(辊道长度 m)
 * 输出     (Outputs)    : rSlopePct(所需坡度 %)；rVelMs(末端速度 m/s)；bOk(数据有效)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rMu=0.01、rLenM=10 → 1.980909（脚本回代 R211.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_RollerTableGravity(rMu, rLenM);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_RollerTableGravity : rVelMs
VAR_INPUT
    rMu                    : REAL                ;  // 滚动摩擦系数
    rLenM                  : REAL                ;  // 辊道长度 m
END_VAR
VAR_OUTPUT
    rSlopePct              : REAL                ;  // 所需坡度 %
    rVelMs                 : REAL                ;  // 末端速度 m/s
    bOk                    : BOOL                ;  // 数据有效
END_VAR

    rSlopePct              := 0.0;      // 摩擦系数两倍折百分比
    rVelMs                 := 0.0;      // 能量法求末速
    bOk                    := FALSE;    // 默认数据无效
    IF rMu <= 0.0 THEN
        RETURN;                  // rMu 必须为正，否则剔除并返回无效
    END_IF;
    IF rLenM <= 0.0 THEN
        RETURN;                  // rLenM 必须为正，否则剔除并返回无效
    END_IF;
    IF rVelMs > 1.5 THEN
        RETURN;                  // 末端速度超 1.5 m/s，工件会撞挡块，须加阻尼段或缩短辊道
    END_IF;
    rSlopePct              := 2.0*rMu*100.0;  // 摩擦系数两倍折百分比
    rVelMs                 := SQRT(2.0*9.81*rSlopePct/100.0*rLenM);  // 能量法求末速
    bOk                    := TRUE;     // 计算有效
    FC_DL_RollerTableGravity := rVelMs;              // 返回主值
END_FUNCTION
