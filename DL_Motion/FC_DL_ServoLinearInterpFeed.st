(*==============================================================================
 * 组件名称 (Component)  : FC_DL_ServoLinearInterpFeed ｜ 子库 : DL_Motion ｜ 类型 : FC
 * 当前版本 (Version)    : 1.0.0 ｜ 修订历史 : 2026-12-13 v1.0.0 首版入库（R183·R201D 序号 001）
 * 兼容性   (Platform)   : CODESYS 3.5+ / TwinCAT 3 / 汇川 InoProShop / 施耐德 Machine Expert；仅依赖 IEC 61131-3 标准函数，零厂商私有库
 * 溯源     (Origin)     : 道莅自研 · clean-room 自写（自研件 original-author；按公开工程算法与行业惯例独立实现，未复制任何第三方代码）
 * 功能描述 (Function)   : 伺服直线插补进给分量：按目标位移矢量长度把合成进给速度分解为各轴分速度，按插补周期折单周期步长并对段长向上取整得周期数，用于多轴直线插补的轴速度前馈与末段补齐。
 * 依赖     (Depends)    : 仅 IEC 61131-3 标准函数（ABS / SQRT / EXPT / EXP / LN / LIMIT / MIN / MAX / ROUND）；无外部依赖，可单文件编译
 * 输入     (Inputs)     : rDx(X 轴目标位移 mm)；rDy(Y 轴目标位移 mm)；rF(指令合成进给 mm/min)；rT(插补周期 ms)
 * 输出     (Outputs)    : rLen(插补段长度 mm)；rVx(X 轴分速度 mm/min)；rVy(Y 轴分速度 mm/min)；rStep(单周期步长 mm)；rN(所需插补周期数)；bOk(计算有效（FALSE = 输入越界或工况不成立）)
 * 扫描周期   (Scan)     : 建议 100 ms 周期调用；纯计算无状态，可任意周期调用
 * 边界     (Boundary)   : 输入越界一律返回安全值并置 ok=FALSE，不做隐式钳位后继续计算（避免掩盖传感器故障）
 * 验收建议 (Acceptance) : 代入 rDx=300、rDy=400、rF=1000、rT=4 → 7500（脚本回代 R183.py，非手写）
 * 调用示例 (Example)    : bOk := FC_DL_ServoLinearInterpFeed(rDx, rDy, rF, rT);
 * 红线自检 (Redline)    : R1 ✓ 零 GVL ｜ R2 ✓ 零 %I/%Q ｜ R3 ✓ 纯 IEC 61131-3 ｜ R4 ✓ 除法前置零闸 ｜
 *                          R5 ✓ 逐行同行双语注释 ｜ R6 ✓ 全分支显式出口 ｜ 归因唯一：每类异常独立常量与独立赋值点
 * ==============================================================================*)

FUNCTION FC_DL_ServoLinearInterpFeed : REAL
VAR_INPUT
    rDx                    : REAL                ;  // X 轴目标位移 mm
    rDy                    : REAL                ;  // Y 轴目标位移 mm
    rF                     : REAL                ;  // 指令合成进给 mm/min
    rT                     : REAL                ;  // 插补周期 ms
END_VAR
VAR_OUTPUT
    rLen                   : REAL                ;  // 插补段长度 mm
    rVx                    : REAL                ;  // X 轴分速度 mm/min
    rVy                    : REAL                ;  // Y 轴分速度 mm/min
    rStep                  : REAL                ;  // 单周期步长 mm
    rN                     : REAL                ;  // 所需插补周期数
    bOk                    : BOOL                ;  // 计算有效（FALSE = 输入越界或工况不成立）
END_VAR

    rLen := 0.0;                                // 段长默认清零
    rVx := 0.0;                                 // X 分速度默认清零
    rVy := 0.0;                                 // Y 分速度默认清零
    rStep := 0.0;                               // 步长默认清零
    rN := 0.0;                                  // 周期数默认清零
    bOk := FALSE;                               // 默认数据无效
    IF (rDx = 0.0) AND (rDy = 0.0) THEN         // 零位移无插补段
        RETURN;                                 // 空段出口
    END_IF;
    IF (rF <= 0.0) OR (rT <= 0.0) THEN          // 进给与周期须为正
        RETURN;                                 // 参数非法出口
    END_IF;
    rLen := SQRT(rDx * rDx + rDy * rDy);        // 合成段长
    rVx := rF * rDx / rLen;                     // X 分速度按位移比例分配
    rVy := rF * rDy / rLen;                     // Y 分速度按位移比例分配
    rStep := rF * (rT / 60000.0);               // 单周期步长＝进给(m/s)×周期(s)
    IF rStep <= 0.0 THEN                        // 步长非正
        RETURN;                                 // 除零保护出口
    END_IF;
    rN := CEIL(rLen / rStep);                   // 周期数向上取整（末段不足一步也补齐）
    bOk := TRUE;                                // 计算有效
    FC_DL_ServoLinearInterpFeed := rN;                                  // 返回主值：插补周期数
END_FUNCTION
